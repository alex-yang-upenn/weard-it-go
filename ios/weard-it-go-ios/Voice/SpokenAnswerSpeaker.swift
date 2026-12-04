import AVFoundation

final class SpokenAnswerSpeaker: NSObject, AVAudioPlayerDelegate {
    private var audioPlayer: AVAudioPlayer?
    private var finishedSpeaking: CheckedContinuation<Void, Never>?
    private var spokenMP3ByText: [String: Data] = [:]

    func speakAndWaitUntilDone(_ text: String) async {
        guard let mp3 = await spokenMP3(for: text) else { return }
        await playAndWaitUntilDone(mp3)
    }

    func playAndWaitUntilDone(_ audio: Data) async {
        guard let player = try? AVAudioPlayer(data: audio) else { return }
        stopSpeaking()
        player.delegate = self
        audioPlayer = player
        await withCheckedContinuation { continuation in
            finishedSpeaking = continuation
            if !player.play() {
                resumeWaitingSpeaker()
            }
        }
    }

    private func spokenMP3(for text: String) async -> Data? {
        if let cachedMP3 = spokenMP3ByText[text] {
            return cachedMP3
        }
        let mp3 = try? await WeardItGoBackendClient()?.spokenMP3(for: text)
        spokenMP3ByText[text] = mp3
        return mp3
    }

    private func stopSpeaking() {
        audioPlayer?.stop()
        audioPlayer = nil
        resumeWaitingSpeaker()
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in self.resumeWaitingSpeaker() }
    }

    private func resumeWaitingSpeaker() {
        finishedSpeaking?.resume()
        finishedSpeaking = nil
    }
}
