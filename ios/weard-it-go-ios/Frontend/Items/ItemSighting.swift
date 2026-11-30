import Foundation

nonisolated struct ItemSighting: Decodable, Identifiable, Sendable, Equatable {
    let frameID: String
    let kind: String
    let label: String
    let receivedAtMilliseconds: Int64
    let imagePath: String
    let metadata: FrameMetadata?

    var id: String { frameID + kind + label }
    var date: Date { Date(timeIntervalSince1970: Double(receivedAtMilliseconds) / 1000) }
    var coordinates: FrameMetadata.Coordinates? { metadata?.telemetry }
    var statusLabel: String {
        switch kind {
        case "left": "Left view"
        case "possible_match": "Possible match"
        default: "In view"
        }
    }

    enum CodingKeys: String, CodingKey {
        case frameID = "frame_id"
        case kind
        case label
        case receivedAtMilliseconds = "received_at_ms"
        case imagePath = "image_url"
        case metadata
    }
}
