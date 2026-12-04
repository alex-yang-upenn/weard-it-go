import AVFoundation
import Speech

nonisolated final class MicrophoneBufferForwarder: @unchecked Sendable {
    private let lock = NSLock()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?

    func forward(to recognitionRequest: SFSpeechAudioBufferRecognitionRequest?) {
        lock.withLock { self.recognitionRequest = recognitionRequest }
    }

    func append(_ buffer: AVAudioPCMBuffer) {
        lock.withLock { recognitionRequest }?.append(buffer)
    }
}
