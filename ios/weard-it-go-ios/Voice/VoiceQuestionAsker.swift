import Observation

@Observable
final class VoiceQuestionAsker {
    let listener = SpokenQuestionListener()
    private(set) var isStartingToListen = false
    @ObservationIgnored var onWake: (() -> Void)?
    @ObservationIgnored private let answerSpeaker = SpokenAnswerSpeaker()
    @ObservationIgnored private var chatStore: SightingChatStore?

    var isActive: Bool {
        isStartingToListen || listener.isListening
    }

    func listenForWakeWord(chatStore: SightingChatStore) async {
        self.chatStore = chatStore
        guard await listener.openMicrophone() else { return }
        waitForWakeWord()
    }

    func toggleListening(chatStore: SightingChatStore) async {
        self.chatStore = chatStore
        if listener.isListening {
            listener.finish()
            return
        }
        guard !isStartingToListen else { return }
        isStartingToListen = true
        defer { isStartingToListen = false }
        if !listener.isMicrophoneOpen {
            guard await listener.openMicrophone() else { return }
        }
        await answerSpeaker.playAndWaitUntilDone(ListeningChime.wavData)
        listener.listen { [weak self] question in self?.answer(question) }
    }

    private func waitForWakeWord() {
        listener.waitForWakeWord(
            onWake: { [weak self] in
                guard let self else { return }
                onWake?()
                Task { await self.answerSpeaker.playAndWaitUntilDone(ListeningChime.wavData) }
            },
            onQuestion: { [weak self] question in self?.answer(question) }
        )
    }

    private func answer(_ question: String?) {
        guard let question, let chatStore else {
            resumeWaitingForWakeWord()
            return
        }
        chatStore.send(question) { [weak self] answer in
            Task { await self?.speakThenWaitForWakeWord(answer) }
        }
    }

    private func speakThenWaitForWakeWord(_ answer: String) async {
        await answerSpeaker.speakAndWaitUntilDone(answer)
        resumeWaitingForWakeWord()
    }

    private func resumeWaitingForWakeWord() {
        guard !listener.isListening, listener.isMicrophoneOpen else { return }
        waitForWakeWord()
    }
}
