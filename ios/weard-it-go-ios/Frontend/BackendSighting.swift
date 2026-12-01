import Foundation

nonisolated struct BackendSighting: Decodable, Identifiable, Sendable, Equatable {
    let frameID: String
    let receivedAtMilliseconds: Int64
    let imagePath: String
    let metadata: FrameMetadata?
    let detectedLabels: [String]?

    var id: String { frameID }
    var date: Date { Date(timeIntervalSince1970: Double(receivedAtMilliseconds) / 1000) }
    var coordinates: FrameMetadata.Coordinates? { metadata?.telemetry }

    enum CodingKeys: String, CodingKey {
        case frameID = "frame_id"
        case receivedAtMilliseconds = "received_at_ms"
        case imagePath = "image_url"
        case metadata
        case detectedLabels = "detected_labels"
    }
}

nonisolated struct FrameMetadata: Decodable, Sendable, Equatable {
    let telemetry: Coordinates?

    nonisolated struct Coordinates: Decodable, Sendable, Equatable {
        let latitude: Double
        let longitude: Double
    }
}
