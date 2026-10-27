import Foundation
import Combine

@MainActor
final class ChecklistStore: ObservableObject {
    @Published private(set) var local: SavedState
    @Published private(set) var connected: Bool
    @Published private(set) var syncing = false
    @Published private(set) var status = "Sin sincronizar"
    @Published var error: String?

    private var secret: String?
    private static let path: URL = {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("checklist-kar.json")
    }()

    init() {
        let disk: SavedState
        if let bytes = try? Data(contentsOf: Self.path),
           let decoded = try? JSONDecoder().decode(SavedState.self, from: bytes) {
            disk = decoded
        } else {
            disk = SavedState()
        }
        local = disk
        secret = SecureKey.read()
        connected = secret != nil
        if connected { status = "Datos locales disponibles" }
        reconcileReminders()
    }

    var visibleTasks: [ChecklistTask] { overlayPending(local.snapshot, local.pending).tasks }
    var activities: [ActivityEvent] { local.snapshot.events }
    var changesPending: Int { local.pending.count }

    private func commit(_ new: SavedState) throws {
        let bytes = try JSONEncoder().encode(new)
        try bytes.write(to: Self.path, options: .atomic)
        local = new
        reconcileReminders()
    }

    private func reconcileReminders() {
        let byId = Dictionary(uniqueKeysWithValues: visibleTasks.map { ($0.id, $0) })
        var changed = local
        for (id, reminder) in local.reminders {
            if let task = byId[id], !task.done {
                if task.title != reminder.title {
                    changed.reminders[id]?.title = task.title
                    let updated = LocalReminder(taskId: id, title: task.title,
                                                firstDate: reminder.firstDate,
                                                frequency: reminder.frequency)
                    Task { try? await TaskNotifications.schedule(updated) }
                }
            } else {
                changed.reminders.removeValue(forKey: id)
                TaskNotifications.cancel(id)
            }
        }
        if changed.reminders != local.reminders {
            // Esta corrección local no afecta la cola de operaciones compartidas.
            if let data = try? JSONEncoder().encode(changed),
               (try? data.write(to: Self.path, options: .atomic)) != nil {
                local = changed
            }
        }
    }

    func connect(entry: String) async {
        guard !syncing else { return }
        syncing = true; error = nil; status = "Validando acceso…"
        defer { syncing = false }
        do {
            let candidate = try ChecklistAPI.parseKey(entry)
            let snapshot = try await ChecklistAPI.read(key: candidate)
            try SecureKey.save(candidate)
            secret = candidate
            connected = true
            var next = local
            next.snapshot = snapshot
            try commit(next)
            status = "Sincronizado"
        } catch {
            self.error = message(error)
            status = "Sin configurar"
        }
    }

    func queue(_ type: String, _ payload: ActionPayload) {
        var next = local
        next.pending.append(PendingAction(type: type, payload: payload))
        do {
            try commit(next)
            status = "Cambio guardado en el iPhone"
            Task { await sync() }
        } catch { self.error = "No se pudo guardar localmente: \(message(error))" }
    }

    func create(_ title: String) {
        let text = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty && text.count <= 130 else { return }
        queue("crear", ActionPayload(id: UUID().uuidString.lowercased(), title: text,
                                      createdAt: ISO8601DateFormatter().string(from: Date())))
    }
    func mark(_ task: ChecklistTask, done: Bool) {
        queue("marcar", ActionPayload(id: task.id, done: done))
    }
    func comment(_ task: ChecklistTask, text: String) {
        let content = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !content.isEmpty && content.count <= 2500 else { return }
        queue("publicarComentario", ActionPayload(id: task.id, comment: content,
                    commentId: UUID().uuidString.lowercased()))
    }
    func deleteComment(_ task: ChecklistTask, _ comment: TaskComment) {
        guard comment.author == "Kar" else { return }
        queue("eliminarComentario", ActionPayload(id: task.id, commentId: comment.id))
    }
    func delete(_ task: ChecklistTask) { queue("eliminar", ActionPayload(id: task.id)) }

    func sync() async {
        guard let secret, !syncing else { return }
        syncing = true; error = nil; status = "Sincronizando…"
        defer { syncing = false }
        do {
            var next = local
            next.snapshot = try await ChecklistAPI.read(key: secret)
            try commit(next)
            while let pending = local.pending.first {
                let received = try await ChecklistAPI.write(key: secret, change: pending)
                next = local
                next.snapshot = received
                next.pending.removeAll { $0.id == pending.id }
                // Respuesta y retiro de la operación se almacenan en una única escritura atómica.
                try commit(next)
            }
            next = local
            next.snapshot = try await ChecklistAPI.read(key: secret)
            try commit(next)
            status = "Sincronizado"
        } catch {
            status = "Sin conexión o error"
            self.error = message(error)
        }
    }

    func discardFirstPending() {
        guard !syncing, !local.pending.isEmpty else { return }
        var next = local
        next.pending.removeFirst()
        do {
            try commit(next)
            status = "Primer cambio descartado"
        } catch { self.error = message(error) }
    }

    func saveReminder(_ item: LocalReminder) async {
        guard visibleTasks.first(where: { $0.id == item.taskId && !$0.done }) != nil else { return }
        do {
            // Programar primero: un error o permiso denegado no crea un recordatorio ficticio.
            try await TaskNotifications.schedule(item)
            var next = local
            next.reminders[item.taskId] = item
            do { try commit(next) }
            catch {
                TaskNotifications.cancel(item.taskId)
                throw error
            }
        } catch { self.error = message(error) }
    }

    func removeReminder(_ id: String) {
        TaskNotifications.cancel(id)
        var next = local
        next.reminders.removeValue(forKey: id)
        do { try commit(next) } catch { self.error = message(error) }
    }

    func disconnect() {
        guard !syncing else { error = "Esperá a que termine la sincronización."; return }
        guard local.pending.isEmpty else {
            error = "Sincronizá los cambios pendientes antes de cambiar la clave."
            return
        }
        let next = SavedState()
        do {
            // Retirar datos y avisos asociados antes de cambiar de usuario.
            for id in local.reminders.keys { TaskNotifications.cancel(id) }
            try commit(next)
            SecureKey.clear()
            secret = nil
            connected = false
            status = "Sin configurar"
        } catch { self.error = message(error) }
    }

    private func message(_ error: Error) -> String {
        if let url = error as? URLError {
            switch url.code {
            case .notConnectedToInternet, .networkConnectionLost, .cannotFindHost:
                return "Sin conexión. Los cambios siguen guardados en este teléfono."
            case .timedOut: return "El servidor tardó demasiado. Probá de nuevo."
            default: break
            }
        }
        return error.localizedDescription
    }
}
