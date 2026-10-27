import SwiftUI

struct RootView: View {
    @StateObject private var store = ChecklistStore()
    @AppStorage("rainEnabled") private var rainEnabled = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Palette.navy.ignoresSafeArea()
            RainBackground(enabled: rainEnabled).ignoresSafeArea()
            if store.connected {
                HomeView(store: store, rainEnabled: $rainEnabled)
            } else {
                SetupView(store: store)
            }
        }
        .foregroundStyle(Palette.text)
        .tint(Palette.neon)
        .alert("Checklist Kar", isPresented: Binding(
            get: { store.error != nil },
            set: { if !$0 { store.error = nil } }
        )) {
            Button("Entendido", role: .cancel) { store.error = nil }
        } message: {
            Text(store.error ?? "")
        }
        .task {
            // iOS no asegura actividad de red permanente cuando la aplicación está cerrada.
            while !Task.isCancelled {
                if store.connected { await store.sync() }
                try? await Task.sleep(nanoseconds: 30_000_000_000)
            }
        }
    }
}

private struct SetupView: View {
    @ObservedObject var store: ChecklistStore
    @State private var entry = ""
    var body: some View {
        ScrollView {
            Spacer(minLength: 120)
            GlassCard(padding: 22) {
                VStack(alignment: .leading, spacing: 14) {
                    Text("CHECKLIST PARA KAR").font(.title2.bold()).foregroundStyle(Palette.text)
                    Text("Kar y Juan · Lista compartida").foregroundStyle(Palette.quiet)
                    Text("Esta aplicación es la versión de Karla para iPhone.")
                    Text("Pegá sólo su clave personal o el enlace /exec?k=... de la implementación compartida. La clave se guarda en Keychain.")
                        .font(.subheadline).foregroundStyle(Palette.quiet)
                    TextField("Clave o enlace personal", text: $entry, axis: .vertical)
                        .lineLimit(2...4).darkInput()
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .privacySensitive()
                    Button {
                        Task { await store.connect(entry: entry) }
                    } label: {
                        if store.syncing { ProgressView().tint(Palette.navy) }
                        else { Text("Conectar") }
                    }
                    .buttonStyle(NeonButtonStyle())
                    .disabled(store.syncing || entry.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .padding(20)
        }
    }
}

private struct HomeView: View {
    @ObservedObject var store: ChecklistStore
    @Binding var rainEnabled: Bool
    @State private var tab = 0
    @State private var newTitle = ""
    @State private var statusFilter: StatusFilter = .all
    @State private var creationFilter: CreationFilter = .all
    @State private var exactDay = Date()
    @State private var fromDay = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
    @State private var toDay = Date()
    @State private var showExactDate = false
    @State private var showRange = false
    @State private var confirmDisconnect = false
    @State private var confirmDiscard = false

    private var filtered: [ChecklistTask] {
        store.visibleTasks.filter {
            matchesFilter($0, status: statusFilter, creation: creationFilter,
                          day: exactDay, from: fromDay, to: toDay)
        }
    }

    var body: some View {
        VStack(spacing: 9) {
            header
            HStack(spacing: 10) {
                tabButton("Tareas", 0)
                tabButton("Actividad", 1)
                Spacer()
            }
            .padding(.horizontal, 14)
            if tab == 0 { taskList } else { activityList }
        }
        .padding(.top, 6)
        .sheet(isPresented: $showExactDate) {
            DateChoiceView(date: $exactDay, title: "Fecha de creación") {
                creationFilter = .date
                showExactDate = false
            }
        }
        .sheet(isPresented: $showRange) {
            RangeChoiceView(from: $fromDay, to: $toDay) {
                creationFilter = .range
                showRange = false
            }
        }
        .confirmationDialog("Descartar el primer cambio pendiente", isPresented: $confirmDiscard) {
            Button("Descartar cambio", role: .destructive) { store.discardFirstPending() }
        } message: {
            Text("Esta operación local se perderá. Si ya llegó al servidor, puede seguir visible en el otro teléfono.")
        }
        .confirmationDialog("Cambiar clave personal", isPresented: $confirmDisconnect) {
            Button("Desconectar este iPhone", role: .destructive) { store.disconnect() }
        } message: {
            Text("Los datos locales y recordatorios de Kar se quitarán. Las tareas compartidas permanecerán en Google Sheets. Sincronizá primero los cambios pendientes.")
        }
    }

    private var header: some View {
        GlassCard(padding: 12, tint: Palette.neon) {
            VStack(alignment: .leading, spacing: 7) {
                Text("CHECKLIST PARA KAR").font(.title2.weight(.heavy))
                Text("Juan y Kar · Lista compartida").font(.caption).foregroundStyle(Palette.quiet)
                HStack {
                    Text("Kar · \(store.status)").font(.caption).foregroundStyle(Palette.quiet)
                    Spacer()
                    Button(rainEnabled ? "Lluvia: sí" : "Lluvia: no") { rainEnabled.toggle() }
                        .font(.caption.weight(.medium))
                }
                if store.changesPending > 0 {
                    HStack {
                        Text("\(store.changesPending) cambios pendientes")
                            .font(.caption).foregroundStyle(Palette.neon)
                        Spacer()
                        if store.status == "Sin conexión o error" {
                            Button("Descartar primero") { confirmDiscard = true }
                                .font(.caption)
                        }
                    }
                }
                if store.syncing { ProgressView().tint(Palette.neon) }
                HStack {
                    Text("\(store.visibleTasks.filter(\.done).count)/\(store.visibleTasks.count) completadas")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Button("Actualizar") { Task { await store.sync() } }
                        .disabled(store.syncing)
                    Button("Clave") { confirmDisconnect = true }
                }
                .font(.subheadline)
            }
        }
        .padding(.horizontal, 14)
    }

    private func tabButton(_ text: String, _ index: Int) -> some View {
        Button(text) { withAnimation(.easeInOut(duration: 0.20)) { tab = index } }
            .font(.subheadline.bold())
            .padding(.horizontal, 16).padding(.vertical, 10)
            .foregroundStyle(tab == index ? Palette.navy : Palette.text)
            .background(tab == index ? Palette.neon : Palette.blue.opacity(0.7),
                        in: RoundedRectangle(cornerRadius: 10))
    }

    private var taskList: some View {
        VStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Menu {
                        ForEach(StatusFilter.allCases) { choice in
                            Button(choice.label) { statusFilter = choice }
                        }
                    } label: { selector("Estado: \(statusFilter.label)") }
                    Menu {
                        ForEach(CreationFilter.allCases) { choice in
                            Button(choice.label) {
                                switch choice {
                                case .date: showExactDate = true
                                case .range: showRange = true
                                default: creationFilter = choice
                                }
                            }
                        }
                    } label: { selector("Creación: \(creationFilter.label)") }
                }
                HStack {
                    Text("Mostrando \(filtered.count) de \(store.visibleTasks.count) tareas")
                        .font(.caption).foregroundStyle(Palette.quiet)
                    Spacer()
                    if statusFilter != .all || creationFilter != .all {
                        Button("Limpiar filtros") {
                            statusFilter = .all
                            creationFilter = .all
                        }
                        .font(.caption)
                    }
                }
            }
            .padding(.horizontal, 14)

            HStack(spacing: 8) {
                TextField("Nueva tarea", text: $newTitle)
                    .darkInput()
                    .onChange(of: newTitle) { value in
                        if value.count > 130 { newTitle = String(value.prefix(130)) }
                    }
                Button("Añadir") {
                    store.create(newTitle)
                    newTitle = ""
                }
                .buttonStyle(NeonButtonStyle())
                .disabled(newTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal, 14)

            ScrollView {
                LazyVStack(spacing: 9) {
                    ForEach(filtered) { task in
                        TaskRow(task: task, store: store)
                    }
                    if filtered.isEmpty {
                        Text(store.visibleTasks.isEmpty ? "Todavía no hay tareas." : "No hay tareas para estos filtros.")
                            .foregroundStyle(Palette.quiet).padding(25)
                    }
                }
                .padding(.horizontal, 14).padding(.bottom, 25)
            }
        }
    }

    private var activityList: some View {
        ScrollView {
            LazyVStack(spacing: 9) {
                ForEach(store.activities) { event in
                    GlassCard(tint: Palette.neon) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(event.text).font(.subheadline.weight(.semibold))
                                .foregroundStyle(Palette.text)
                            Text(abbreviatedDate(event.date))
                                .font(.caption).foregroundStyle(Palette.quiet)
                        }
                    }
                }
                if store.activities.isEmpty {
                    Text("Aún no hay actividad sincronizada.")
                        .foregroundStyle(Palette.quiet).padding(25)
                }
            }
            .padding(.horizontal, 14).padding(.bottom, 25)
        }
    }

    private func selector(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.medium))
            .lineLimit(1).minimumScaleFactor(0.77)
            .foregroundStyle(Palette.text)
            .padding(.horizontal, 10).padding(.vertical, 11)
            .frame(maxWidth: .infinity)
            .background(Palette.blue.opacity(0.7), in: RoundedRectangle(cornerRadius: 11))
            .overlay(RoundedRectangle(cornerRadius: 11).stroke(Palette.accent.opacity(0.5)))
    }
}

private struct TaskRow: View {
    let task: ChecklistTask
    @ObservedObject var store: ChecklistStore
    @State private var expanded = false
    @State private var comment = ""
    @State private var deleteConfirm = false
    @State private var reminderEditor = false

    var body: some View {
        GlassCard(tint: task.done ? Palette.neon : Palette.accent) {
            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .top, spacing: 10) {
                    Button { store.mark(task, done: !task.done) } label: {
                        Image(systemName: task.done ? "checkmark.square.fill" : "square")
                            .font(.title2).foregroundStyle(task.done ? Palette.neon : Palette.quiet)
                    }
                    .accessibilityLabel(task.done ? "Marcar pendiente" : "Marcar completada")
                    Text(task.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(task.done ? Palette.quiet : Palette.text)
                        .strikethrough(task.done, color: Palette.quiet)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button("Borrar") { deleteConfirm = true }
                        .font(.caption.weight(.semibold))
                }
                Text("Creada por \(task.createdBy) · Última edición: \(task.editedBy)")
                    .font(.caption2).foregroundStyle(Palette.quiet)
                HStack {
                    Button("Comentarios (\(task.comments.count)) \(expanded ? "−" : "+")") {
                        withAnimation(.easeInOut(duration: 0.22)) { expanded.toggle() }
                    }
                    Spacer()
                    if !task.done {
                        Button(store.local.reminders[task.id] == nil ? "Recordar" : "Recordatorio ✓") {
                            reminderEditor = true
                        }
                        .foregroundStyle(Palette.neon)
                    }
                }
                .font(.caption.weight(.semibold))
                if expanded {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(task.comments) { item in
                            Divider().background(Palette.accent.opacity(0.2))
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(item.author).font(.subheadline.bold()).foregroundStyle(Palette.accent)
                                    Text(item.text).foregroundStyle(Palette.text)
                                        .font(.subheadline)
                                    Text(abbreviatedDate(item.date))
                                        .font(.caption2).foregroundStyle(Palette.quiet)
                                }
                                Spacer(minLength: 4)
                                if item.author == "Kar" {
                                    Button("Borrar") { store.deleteComment(task, item) }
                                        .font(.caption)
                                }
                            }
                        }
                        TextField("Escribir comentario", text: $comment, axis: .vertical)
                            .lineLimit(2...6).darkInput()
                            .onChange(of: comment) { value in
                                if value.count > 2500 { comment = String(value.prefix(2500)) }
                            }
                        Button("Publicar") {
                            store.comment(task, text: comment)
                            comment = ""
                        }
                        .buttonStyle(NeonButtonStyle())
                        .disabled(comment.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
        }
        .alert("Eliminar tarea", isPresented: $deleteConfirm) {
            Button("Eliminar", role: .destructive) { store.delete(task) }
            Button("Cancelar", role: .cancel) { }
        } message: { Text("Se eliminará la tarea y sus comentarios para Juan y Kar.") }
        .sheet(isPresented: $reminderEditor) {
            ReminderEditor(task: task, store: store)
        }
    }
}

private struct ReminderEditor: View {
    let task: ChecklistTask
    @ObservedObject var store: ChecklistStore
    @Environment(\.dismiss) private var dismiss
    @State private var firstDate: Date
    @State private var frequency: ReminderFrequency

    init(task: ChecklistTask, store: ChecklistStore) {
        self.task = task
        self.store = store
        let existing = store.local.reminders[task.id]
        _firstDate = State(initialValue: existing?.firstDate ??
            Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date().addingTimeInterval(3600))
        _frequency = State(initialValue: existing?.frequency ?? .once)
    }

    private var draft: LocalReminder {
        LocalReminder(taskId: task.id, title: task.title, firstDate: firstDate,
                      frequency: frequency)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Aviso en este iPhone") {
                    Text(task.title)
                    Picker("Frecuencia", selection: $frequency) {
                        ForEach(ReminderFrequency.allCases) { item in
                            Text(item.label).tag(item)
                        }
                    }
                    DatePicker("Primer aviso", selection: $firstDate,
                               in: Date()..., displayedComponents: [.date, .hourAndMinute])
                }
                if !TaskNotifications.firstOccurrenceIsValid(draft) {
                    Section {
                        Text("Elegí una hora futura. Para una repetición, el primer aviso debe caer en el próximo ciclo: una hora, un día o una semana.")
                            .foregroundStyle(Palette.danger)
                    }
                }
                Section {
                    Button("Guardar recordatorio") {
                        Task { await store.saveReminder(draft) }
                        dismiss()
                    }
                    .disabled(!TaskNotifications.firstOccurrenceIsValid(draft))
                    if store.local.reminders[task.id] != nil {
                        Button("Quitar recordatorio", role: .destructive) {
                            store.removeReminder(task.id)
                            dismiss()
                        }
                    }
                }
                Section {
                    Text("Los comentarios no generan avisos. Las notificaciones sólo se configuran en el dispositivo de Kar.")
                        .font(.caption)
                }
            }
            .navigationTitle("Recordatorio")
            .toolbar { ToolbarItem(placement: .confirmationAction) {
                Button("Cerrar") { dismiss() }
            }}
        }
        .presentationDetents([.medium, .large])
    }
}

private struct DateChoiceView: View {
    @Binding var date: Date
    let title: String
    let confirm: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                DatePicker(title, selection: $date, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                Button("Aplicar filtro", action: confirm).buttonStyle(NeonButtonStyle())
                Spacer()
            }
            .padding(16)
            .navigationTitle(title)
            .toolbar { ToolbarItem(placement: .cancellationAction) {
                Button("Cancelar") { dismiss() }
            }}
        }
    }
}

private struct RangeChoiceView: View {
    @Binding var from: Date
    @Binding var to: Date
    let confirm: () -> Void
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Desde", selection: $from, displayedComponents: .date)
                DatePicker("Hasta", selection: $to, displayedComponents: .date)
                if Calendar.current.startOfDay(for: from) > Calendar.current.startOfDay(for: to) {
                    Text("Desde debe ser anterior o igual a Hasta.")
                        .foregroundStyle(Palette.danger)
                }
                Button("Aplicar") { confirm() }
                    .disabled(Calendar.current.startOfDay(for: from) > Calendar.current.startOfDay(for: to))
            }
            .navigationTitle("Rango de creación")
            .toolbar { ToolbarItem(placement: .cancellationAction) {
                Button("Cancelar") { dismiss() }
            }}
        }
    }
}
