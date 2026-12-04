import Foundation

nonisolated struct ItemSighting: Decodable, Identifiable, Sendable, Equatable {
    let frameID: String
    let kind: String
    let label: String
    let receivedAtMilliseconds: Int64
    let imagePath: String
    let metadata: FrameMetadata?
    let matchedBox: [Double]?

    var id: String { frameID + kind + label }
    var date: Date { Date(timeIntervalSince1970: Double(receivedAtMilliseconds) / 1000) }
    var coordinates: FrameMetadata.Coordinates? { metadata?.telemetry }
    var statusLabel: String { "Seen" }

    enum CodingKeys: String, CodingKey {
        case frameID = "frame_id"
        case kind
        case label
        case receivedAtMilliseconds = "received_at_ms"
        case imagePath = "image_url"
        case metadata
        case matchedBox = "matched_box"
    }
}
