import Foundation

@main
struct LogicTests {
    static func main() throws {
        let json = """
        {"tareas":[{"id":"cafe","titulo":"Tomar café","hecha":true,"creadaPor":"Juan","creadaEl":"2026-10-27T10:15:00.000Z","editadaPor":"Kar","editadaEl":"2026-10-27T11:00:00.000Z","comentarios":[{"id":"co1","autor":"Kar","texto":"Listo","fecha":"2026-10-27T11:00:00.000Z"}]}],"eventos":[{"fecha":"2026-10-27T11:00:00.000Z","persona":"Kar","accion":"comentó","tarea":"Tomar café"}]}
        """
        var base = try JSONDecoder().decode(Snapshot.self, from: Data(json.utf8))
        precondition(base.tasks.count == 1)
        precondition(base.tasks[0].comments[0].author == "Kar")
        precondition(base.events[0].text == "Kar comentó en: Tomar café")
        let newID = "55555555-aaaa-bbbb-cccc-111111111111"
        let change = PendingAction(id: "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee", type: "crear",
                                   payload: ActionPayload(id: newID, title: "Tarea offline",
                                   createdAt: "2026-10-27T12:00:00Z"))
        var view = overlayPending(base, [change])
        precondition(view.tasks.count == 2 && view.tasks[0].title == "Tarea offline")
        let same = overlayPending(base, [change, change])
        precondition(same.tasks.filter { $0.id == newID }.count == 1)
        let mark = PendingAction(type: "marcar", payload: ActionPayload(id: newID, done: true))
        view = overlayPending(base, [change, mark])
        precondition(view.tasks.first!.done)
        let comment = PendingAction(type: "publicarComentario",
                                    payload: ActionPayload(id: "cafe", comment: "Hola", commentId: "c2"))
        view = overlayPending(base, [comment])
        precondition(view.tasks[0].comments.count == 2)
        let delete = PendingAction(type: "eliminarComentario", payload: ActionPayload(id: "cafe", commentId: "c2"))
        view = overlayPending(base, [comment, delete])
        precondition(view.tasks[0].comments.count == 1)
        let taskDelete = PendingAction(type: "eliminar", payload: ActionPayload(id: "cafe"))
        precondition(overlayPending(base, [taskDelete]).tasks.isEmpty)
        let cal = Calendar(identifier: .gregorian)
        let today = parsedCreationDate("2026-10-27T10:15:00Z")!
        precondition(matchesFilter(base.tasks[0], status: .finished, creation: .today,
                                   day: today, from: today, to: today, now: today, calendar: cal))
        precondition(!matchesFilter(base.tasks[0], status: .pending, creation: .all,
                                    day: today, from: today, to: today, now: today, calendar: cal))
        precondition(matchesFilter(base.tasks[0], status: .all, creation: .range,
                                   day: today, from: today, to: today, now: today, calendar: cal))
        precondition(!matchesFilter(base.tasks[0], status: .all, creation: .range,
                                    day: today, from: today.addingTimeInterval(86400), to: today,
                                    now: today, calendar: cal))
        base.events = []
        let encoded = try JSONEncoder().encode(base)
        let decodedAgain = try JSONDecoder().decode(Snapshot.self, from: encoded)
        precondition(decodedAgain.tasks.count == 1)
        print("PASS: decodificación API, overlay offline, comentarios, eliminaciones y filtros de fecha")
    }
}
