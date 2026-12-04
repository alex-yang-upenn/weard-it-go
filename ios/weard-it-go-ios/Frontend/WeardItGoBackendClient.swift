import Foundation

struct WeardItGoBackendClient {
    let backendURL: URL
    let userID: String

    init?(settings: StreamSettings = .load(), userID: String = UserIdentity.userID) {
        guard let url = URL(string: settings.backendURL.trimmingCharacters(in: .whitespaces)), url.scheme != nil else { return nil }
        backendURL = url
        self.userID = userID
    }

    func replaceTrackedItemNames(_ itemNames: [String]) async throws {
        var request = URLRequest(url: itemsURL)
        request.httpMethod = "PUT"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(["names": itemNames])
        let (_, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
    }

    func recentItemSightings() async throws -> [ItemSighting] {
        try await decode([ItemSighting].self, from: URLRequest(url: itemsURL.appending(path: "sightings")))
    }

    func dismissSighting(itemName: String, frameID: String) async throws {
        var request = URLRequest(url: itemsURL.appending(path: "sightings").appending(path: "dismissals"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(["item_name": itemName, "frame_id": frameID])
        let (_, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
    }

    func chat(_ turns: [ChatTurn]) async throws -> ChatReply {
        var request = URLRequest(url: backendURL.appending(path: "chat"))
        request.httpMethod = "POST"
        request.timeoutInterval = 180
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(ChatRequestBody(
            userID: userID,
            timeZone: TimeZone.current.identifier,
            messages: turns.map { ChatRequestBody.Message(role: $0.role.rawValue, content: $0.text) }
        ))
        return try await decode(ChatReply.self, from: request)
    }

    func spokenMP3(for text: String) async throws -> Data {
        var request = URLRequest(url: backendURL.appending(path: "speech"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(["text": text])
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return data
    }

    func imageURL(path: String) -> URL? {
        URL(string: path, relativeTo: backendURL)
    }

    private var itemsURL: URL {
        backendURL.appending(path: "users").appending(path: userID).appending(path: "items")
    }

    private func decode<Value: Decodable>(_ type: Value.Type, from request: URLRequest) async throws -> Value {
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(Value.self, from: data)
    }
}
