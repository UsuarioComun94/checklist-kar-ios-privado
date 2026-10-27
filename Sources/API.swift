import Foundation

private struct ApiRequest: Encodable {
    let clave: String
    let accion: String
    let opId: String?
    let tipo: String?
    let carga: ActionPayload?
}

private struct ApiResponse: Decodable {
    let ok: Bool
    let persona: String?
    let datos: Snapshot?
    let error: String?
}

enum ChecklistAPI {
    static let endpoint = URL(string: "https://script.google.com/macros/s/AKfycbzLx6UWd4KHXyKPTlx6KQSh_sK5bnMV001oWnJPNuk2ZPakYA1Bf1IQB5DsZYS9_aZI/exec")!

    static func parseKey(_ entry: String) throws -> String {
        let text = entry.trimmingCharacters(in: .whitespacesAndNewlines)
        let key: String
        if text.lowercased().hasPrefix("https://") {
            guard let components = URLComponents(string: text),
                  components.scheme == "https", components.host == "script.google.com",
                  components.path == endpoint.path, components.port == nil,
                  components.queryItems?.filter({ $0.name == "k" }).count == 1,
                  let k = components.queryItems?.first(where: { $0.name == "k" })?.value else {
                throw ApiFailure.invalidKey
            }
            key = k
        } else {
            key = text.hasPrefix("k=") ? String(text.dropFirst(2)) : text
        }
        let valid = key.count == 64 && key.utf8.allSatisfy {
            (48...57).contains($0) || (65...70).contains($0) || (97...102).contains($0)
        }
        guard valid else { throw ApiFailure.invalidKey }
        return key
    }

    static func read(key: String) async throws -> Snapshot {
        try await send(key: key, action: "leer", change: nil)
    }

    static func write(key: String, change: PendingAction) async throws -> Snapshot {
        try await send(key: key, action: "guardar", change: change)
    }

    private static func send(key: String, action: String, change: PendingAction?) async throws -> Snapshot {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("text/plain; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(ApiRequest(
            clave: key, accion: action, opId: change?.id,
            tipo: change?.type, carga: change?.payload
        ))
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw ApiFailure.server("Respuesta HTTP inválida")
        }
        guard let decoded = try? JSONDecoder().decode(ApiResponse.self, from: data) else {
            throw ApiFailure.server("El servidor no devolvió JSON. Revisá la publicación /exec de Apps Script.")
        }
        guard decoded.ok else { throw ApiFailure.server(decoded.error ?? "Error del servidor") }
        guard decoded.persona == "Kar" else { throw ApiFailure.server("Esta clave no pertenece a Kar.") }
        guard let snapshot = decoded.datos else { throw ApiFailure.server("Respuesta sin tareas") }
        return snapshot
    }
}

enum ApiFailure: LocalizedError {
    case invalidKey
    case server(String)
    var errorDescription: String? {
        switch self {
        case .invalidKey: "Pegá la clave personal de Kar o su enlace /exec?k=..."
        case .server(let message): message
        }
    }
}
