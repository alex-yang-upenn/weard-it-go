import Foundation

enum ListeningChime {
    static let wavData = makeTwoNoteChime()

    private static let sampleRate = 44_100
    private static let durationSeconds = 0.45
    private static let notes: [(frequency: Double, startSeconds: Double)] = [(880, 0), (1_318.5, 0.11)]

    private static func makeTwoNoteChime() -> Data {
        let sampleCount = Int(Double(sampleRate) * durationSeconds)
        let samples = (0..<sampleCount).map { index -> Int16 in
            let time = Double(index) / Double(sampleRate)
            var value = 0.0
            for note in notes where time >= note.startSeconds {
                let noteTime = time - note.startSeconds
                let envelope = min(noteTime / 0.005, 1) * exp(-noteTime * 9)
                value += sin(2 * .pi * note.frequency * noteTime) * envelope * 0.35
            }
            return Int16(max(-1, min(1, value)) * Double(Int16.max))
        }
        return wavFile(containing: samples)
    }

    private static func wavFile(containing samples: [Int16]) -> Data {
        var data = Data()
        func append<Value: FixedWidthInteger>(_ value: Value) {
            withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
        }
        let byteCount = samples.count * MemoryLayout<Int16>.size
        data.append(contentsOf: Array("RIFF".utf8))
        append(UInt32(36 + byteCount))
        data.append(contentsOf: Array("WAVEfmt ".utf8))
        append(UInt32(16))
        append(UInt16(1))
        append(UInt16(1))
        append(UInt32(sampleRate))
        append(UInt32(sampleRate * 2))
        append(UInt16(2))
        append(UInt16(16))
        data.append(contentsOf: Array("data".utf8))
        append(UInt32(byteCount))
        samples.forEach { append($0) }
        return data
    }
}
