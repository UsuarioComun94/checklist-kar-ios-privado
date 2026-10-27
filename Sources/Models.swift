import Foundation

// Contrato compartido con ApiAPK.gs. La identidad de esta variante es siempre "Kar".
struct TaskComment: Codable, Identifiable, Equatable {
    let id: String
    let author: String
    let text: String
    let date: String

    enum CodingKeys: String, CodingKey {
        case id, author = "autor", text = "texto", date = "fecha"
    }
}

struct ChecklistTask: Codable, Identifiable, Equatable {
    let id: String
    let title: String
    var done: Bool
    let createdBy: String
    let createdAt: String
    var editedBy: String
    var editedAt: String
    var comments: [TaskComment]

    enum CodingKeys: String, CodingKey {
        case id, title = "titulo", done = "hecha"
        case createdBy = "creadaPor", createdAt = "creadaEl"
        case editedBy = "editadaPor", editedAt = "editadaEl"
        case comments = "comentarios"
    }
}

struct ActivityEvent: Codable, Identifiable, Equatable {
    let date: String
    let person: String
    let action: String
    let task: String
    var id: String { "\(date)|\(person)|\(action)|\(task)" }
    enum CodingKeys: String, CodingKey {
        case date = "fecha", person = "persona", action = "accion", task = "tarea"
    }
    var text: String {
        let preposition = action == "comentó" ? " en" : ""
        return "\(person) \(action)\(preposition): \(task)"
    }
}

struct Snapshot: Codable, Equatable {
    var tasks: [ChecklistTask] = []
    var events: [ActivityEvent] = []
    enum CodingKeys: String, CodingKey {
        case tasks = "tareas", events = "eventos"
    }
}

struct ActionPayload: Codable, Equatable {
    var id: String
    var title: String? = nil
    var done: Bool? = nil
    var comment: String? = nil
    var commentId: String? = nil
    var createdAt: String? = nil

    enum CodingKeys: String, CodingKey {
        case id, title = "titulo", done = "hecha", comment = "comentario"
        case commentId, createdAt = "creadaEl"
    }
}

struct PendingAction: Codable, Equatable, Identifiable {
    var id: String = UUID().uuidString.lowercased()
    let type: String
    let payload: ActionPayload
}

struct LocalReminder: Codable, Equatable {
    let taskId: String
    var title: String
    var firstDate: Date
    var frequency: ReminderFrequency
}

enum ReminderFrequency: String, Codable, CaseIterable, Identifiable {
    case once, hourly, daily, weekly
    var id: String { rawValue }
    var label: String {
        switch self {
        case .once: "Una vez"
        case .hourly: "Cada hora"
        case .daily: "Cada día"
        case .weekly: "Cada semana"
        }
    }
}

struct SavedState: Codable {
    var snapshot: Snapshot = Snapshot()
    var pending: [PendingAction] = []
    var reminders: [String: LocalReminder] = [:]
}

func overlayPending(_ snapshot: Snapshot, _ pending: [PendingAction], author: String = "Kar") -> Snapshot {
    var result = snapshot
    for operation in pending {
        let p = operation.payload
        let index = result.tasks.firstIndex(where: { $0.id == p.id })
        switch operation.type {
        case "crear":
            if index == nil, let title = p.title {
                result.tasks.insert(ChecklistTask(id: p.id, title: title, done: false,
                    createdBy: author, createdAt: p.createdAt ?? "", editedBy: author,
                    editedAt: "", comments: []), at: 0)
            }
        case "marcar":
            if let index, let done = p.done {
                result.tasks[index].done = done
                result.tasks[index].editedBy = author
                result.tasks[index].editedAt = "Pendiente de sincronizar"
            }
        case "publicarComentario":
            if let index, let text = p.comment, let cid = p.commentId,
               !result.tasks[index].comments.contains(where: { $0.id == cid }) {
                result.tasks[index].comments.append(TaskComment(id: cid, author: author,
                    text: text, date: "Pendiente de sincronizar"))
            }
        case "eliminarComentario":
            if let index, let cid = p.commentId {
                result.tasks[index].comments.removeAll { $0.id == cid }
            }
        case "eliminar":
            if let index { result.tasks.remove(at: index) }
        default: break
        }
    }
    return result
}

enum StatusFilter: String, CaseIterable, Identifiable {
    case all, pending, finished
    var id: String { rawValue }
    var label: String {
        switch self {
        case .all: "Todas"
        case .pending: "No finalizadas"
        case .finished: "Finalizadas"
        }
    }
}

enum CreationFilter: String, CaseIterable, Identifiable {
    case all, today, yesterday, last7, month, date, range
    var id: String { rawValue }
    var label: String {
        switch self {
        case .all: "Todas las fechas"
        case .today: "Hoy"
        case .yesterday: "Ayer"
        case .last7: "Últimos 7 días"
        case .month: "Este mes"
        case .date: "Elegir día"
        case .range: "Elegir rango"
        }
    }
}

func parsedCreationDate(_ string: String, in calendar: Calendar = .current) -> Date? {
    let iso = ISO8601DateFormatter()
    iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    if let date = iso.date(from: string) { return date }
    iso.formatOptions = [.withInternetDateTime]
    if let date = iso.date(from: string) { return date }
    guard string.count >= 10 else { return nil }
    let localDate = DateFormatter()
    localDate.calendar = calendar
    localDate.locale = Locale(identifier: "en_US_POSIX")
    localDate.timeZone = calendar.timeZone
    localDate.dateFormat = "yyyy-MM-dd"
    return localDate.date(from: String(string.prefix(10)))
}

func matchesFilter(_ task: ChecklistTask, status: StatusFilter, creation: CreationFilter,
                   day: Date, from: Date, to: Date, now: Date = Date(), calendar: Calendar = .current) -> Bool {
    switch status {
    case .all: break
    case .pending: if task.done { return false }
    case .finished: if !task.done { return false }
    }
    if creation == .all { return true }
    guard let created = parsedCreationDate(task.createdAt, in: calendar) else { return false }
    let startToday = calendar.startOfDay(for: now)
    let start = calendar.startOfDay(for: created)
    switch creation {
    case .all: return true
    case .today: return start == startToday
    case .yesterday: return start == calendar.date(byAdding: .day, value: -1, to: startToday)
    case .last7:
        guard let lower = calendar.date(byAdding: .day, value: -6, to: startToday) else { return false }
        return start >= lower && start <= startToday
    case .month:
        return calendar.isDate(created, equalTo: now, toGranularity: .month) &&
            calendar.isDate(created, equalTo: now, toGranularity: .year)
    case .date: return start == calendar.startOfDay(for: day)
    case .range:
        let lower = calendar.startOfDay(for: from)
        let upper = calendar.startOfDay(for: to)
        return lower <= upper && start >= lower && start <= upper
    }
}

func abbreviatedDate(_ raw: String) -> String {
    guard let date = parsedCreationDate(raw) else { return raw }
    return date.formatted(date: .abbreviated, time: .shortened)
}
