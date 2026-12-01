import Foundation

struct ChatTurn: Identifiable, Equatable {
    enum Role: String { case user, assistant }

    let id = UUID()
    let role: Role
    let text: String
    var searches: [String] = []
    var sightings: [BackendSighting] = []
}

nonisolated struct ChatReply: Decodable, Sendable {
    let reply: String
    let searches: [String]
    let sightings: [BackendSighting]
}

nonisolated struct ChatRequestBody: Encodable, Sendable {
    nonisolated struct Message: Encodable, Sendable {
        let role: String
        let content: String
    }

    let userID: String
    let timeZone: String
    let messages: [Message]

    enum CodingKeys: String, CodingKey {
        case userID = "user_id"
        case timeZone = "time_zone"
        case messages
    }
}
