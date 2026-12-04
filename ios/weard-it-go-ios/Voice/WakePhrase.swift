import Foundation

enum WakePhrase {
    static let spoken = "Hey Spot"

    static func textAfterWakePhrase(in transcript: String) -> String? {
        guard let match = transcript.firstMatch(of: #/(?i)\b(hey|hi|hay|ok|okay)[\s,.!]+spot\b[\s,.!?]*/#) else { return nil }
        return String(transcript[match.range.upperBound...])
    }
}
