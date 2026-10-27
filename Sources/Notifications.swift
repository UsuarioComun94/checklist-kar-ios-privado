import Foundation
import UserNotifications

// Avisos locales propios del iPhone: no se guardan en Sheets ni generan comentarios.
enum TaskNotifications {
    private static func identifier(_ id: String) -> String { "reminder:\(id)" }

    static func cancel(_ taskId: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier(taskId)])
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: [identifier(taskId)])
    }

    static func trigger(for item: LocalReminder) -> UNCalendarNotificationTrigger {
        let calendar = Calendar.current
        let units: Set<Calendar.Component>
        switch item.frequency {
        case .once: units = [.year, .month, .day, .hour, .minute]
        case .hourly: units = [.minute]
        case .daily: units = [.hour, .minute]
        case .weekly: units = [.weekday, .hour, .minute]
        }
        var components = calendar.dateComponents(units, from: item.firstDate)
        components.second = 0
        return UNCalendarNotificationTrigger(dateMatching: components, repeats: item.frequency != .once)
    }

    // En iOS, una regla repetitiva no lleva fecha de comienzo. Para garantizar
    // el PRIMER aviso elegido, su próxima coincidencia debe ser esa fecha.
    static func firstOccurrenceIsValid(_ item: LocalReminder, now: Date = Date()) -> Bool {
        guard item.firstDate > now else { return false }
        guard let next = trigger(for: item).nextTriggerDate() else { return false }
        return abs(next.timeIntervalSince(item.firstDate)) <= 60
    }

    static func schedule(_ item: LocalReminder) async throws {
        guard firstOccurrenceIsValid(item) else {
            throw ApiFailure.server("Para repetir, elegí la próxima ocurrencia: dentro de una hora, un día o una semana según la frecuencia.")
        }
        let center = UNUserNotificationCenter.current()
        let allowed = try await center.requestAuthorization(options: [.alert, .sound, .badge])
        guard allowed else {
            throw ApiFailure.server("Para recibir avisos, habilitá las notificaciones de Checklist Kar en Ajustes.")
        }
        let content = UNMutableNotificationContent()
        content.title = "Tarea pendiente · Kar"
        content.body = item.title
        content.sound = .default
        content.userInfo = ["taskId": item.taskId]
        content.threadIdentifier = "tareas"
        let request = UNNotificationRequest(identifier: identifier(item.taskId),
                                            content: content, trigger: trigger(for: item))
        try await center.add(request)
    }
}
