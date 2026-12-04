import AVFoundation
import Observation
import Speech

@Observable
final class SpokenQuestionListener {
    private(set) var isListening = false
    private(set) var isWaitingForWakeWord = false
    private(set) var transcript = ""
    private(set) var recentMicrophoneLevels = SpokenQuestionListener.silentLevels
    var errorText: String?

    @ObservationIgnored private var audioEngine = AVAudioEngine()
    @ObservationIgnored private let microphoneBufferForwarder = MicrophoneBufferForwarder()
    @ObservationIgnored private var audioRouteChangeWatcher: Task<Void, Never>?
    @ObservationIgnored private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    @ObservationIgnored private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    @ObservationIgnored private var recognitionTask: SFSpeechRecognitionTask?
    @ObservationIgnored private var silenceTimer: Task<Void, Never>?
    @ObservationIgnored private var announceWake: (() -> Void)?
    @ObservationIgnored private var deliverQuestion: ((String?) -> Void)?
    @ObservationIgnored private var prefersOnDeviceRecognition = true

    private static let silenceBeforeSpeaking: Duration = .seconds(8)
    private static let silenceAfterSpeaking: Duration = .seconds(1.5)
    private static let wakeRecognitionRestartInterval: Duration = .seconds(50)
    private static let wakeRecognitionRetryDelay: Duration = .seconds(1)
    private static let silentLevels = [Float](repeating: 0, count: 28)

    var isMicrophoneOpen: Bool {
        audioEngine.isRunning
    }

    func openMicrophone() async -> Bool {
        guard await Self.requestMicrophoneAndSpeechPermission() else {
            errorText = "Allow the microphone and speech recognition for WIG in Settings."
            return false
        }
        closeMicrophone()
        audioEngine = AVAudioEngine()
        do {
            try GlassesHeadsetAudioSession.activate()
            try startMicrophone()
        } catch {
            audioEngine.inputNode.removeTap(onBus: 0)
            errorText = "Couldn’t start the microphone. \(error.localizedDescription)"
            return false
        }
        errorText = nil
        restartMicrophoneWhenAudioRouteChanges()
        return true
    }

    func waitForWakeWord(onWake: @escaping () -> Void, onQuestion: @escaping (String?) -> Void) {
        stopRecognition()
        isListening = false
        isWaitingForWakeWord = true
        announceWake = onWake
        deliverQuestion = onQuestion
        startRecognition()
        restartSilenceTimer(after: Self.wakeRecognitionRestartInterval)
    }

    func listen(onQuestion: @escaping (String?) -> Void) {
        stopRecognition()
        isWaitingForWakeWord = false
        deliverQuestion = onQuestion
        beginListening(with: "")
        startRecognition()
        restartSilenceTimer(after: Self.silenceBeforeSpeaking)
    }

    func finish() {
        guard isListening else { return }
        isListening = false
        stopRecognition()
        let question = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        let deliver = deliverQuestion
        deliverQuestion = nil
        deliver?(question.isEmpty ? nil : question)
    }

    func closeMicrophone() {
        stopRecognition()
        isListening = false
        isWaitingForWakeWord = false
        audioRouteChangeWatcher?.cancel()
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
    }

    private func beginListening(with initialTranscript: String) {
        transcript = initialTranscript
        recentMicrophoneLevels = Self.silentLevels
        isListening = true
    }

    private func startRecognition() {
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.contextualStrings = [WakePhrase.spoken, "Spot"]
        if prefersOnDeviceRecognition, speechRecognizer?.supportsOnDeviceRecognition == true {
            request.requiresOnDeviceRecognition = true
        }
        let isOnDeviceRequest = request.requiresOnDeviceRecognition
        let requestID = ObjectIdentifier(request)
        recognitionRequest = request
        microphoneBufferForwarder.forward(to: request)
        recognitionTask = speechRecognizer?.recognitionTask(
            with: request,
            resultHandler: Self.makeRecognitionHandler { [weak self] text, isFinal, dictationIsDisabled in
                guard let self, self.recognitionRequest.map(ObjectIdentifier.init) == requestID else { return }
                if dictationIsDisabled {
                    self.handleDictationRefused(byOnDeviceRequest: isOnDeviceRequest)
                } else {
                    self.receiveTranscript(text, isFinal: isFinal)
                }
            }
        )
    }

    private func stopRecognition() {
        silenceTimer?.cancel()
        microphoneBufferForwarder.forward(to: nil)
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        recognitionRequest = nil
        recognitionTask = nil
    }

    private func handleDictationRefused(byOnDeviceRequest: Bool) {
        guard byOnDeviceRequest, isWaitingForWakeWord || isListening else {
            stopListeningBecauseDictationIsDisabled()
            return
        }
        prefersOnDeviceRecognition = false
        stopRecognition()
        startRecognition()
        restartSilenceTimer(after: isListening ? Self.silenceBeforeSpeaking : Self.wakeRecognitionRestartInterval)
    }

    private func stopListeningBecauseDictationIsDisabled() {
        errorText = "Voice needs Siri or Dictation. Turn on Dictation in Settings → General → Keyboard, and check Screen Time → Content & Privacy Restrictions → Allowed Apps → Siri & Dictation."
        isWaitingForWakeWord = false
        if isListening {
            transcript = ""
            finish()
        } else {
            stopRecognition()
        }
    }

    private func receiveTranscript(_ text: String?, isFinal: Bool) {
        if isWaitingForWakeWord {
            receiveWhileWaitingForWakeWord(text, isFinal: isFinal)
        } else if isListening {
            receiveQuestion(text, isFinal: isFinal)
        }
    }

    private func receiveWhileWaitingForWakeWord(_ text: String?, isFinal: Bool) {
        if let text, let questionSoFar = WakePhrase.textAfterWakePhrase(in: text) {
            isWaitingForWakeWord = false
            beginListening(with: questionSoFar)
            restartSilenceTimer(after: questionSoFar.isEmpty ? Self.silenceBeforeSpeaking : Self.silenceAfterSpeaking)
            announceWake?()
        } else if isFinal {
            restartWakeRecognition(after: Self.wakeRecognitionRetryDelay)
        }
    }

    private func receiveQuestion(_ text: String?, isFinal: Bool) {
        if let text {
            let question = WakePhrase.textAfterWakePhrase(in: text) ?? text
            if question != transcript {
                transcript = question
                restartSilenceTimer(after: Self.silenceAfterSpeaking)
            }
        }
        if isFinal || text == nil {
            finish()
        }
    }

    private func restartWakeRecognition(after delay: Duration) {
        stopRecognition()
        silenceTimer = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled, let self, self.isWaitingForWakeWord else { return }
            self.startRecognition()
            self.restartSilenceTimer(after: Self.wakeRecognitionRestartInterval)
        }
    }

    private func restartSilenceTimer(after silence: Duration) {
        silenceTimer?.cancel()
        silenceTimer = Task { [weak self] in
            try? await Task.sleep(for: silence)
            guard !Task.isCancelled, let self else { return }
            if self.isWaitingForWakeWord {
                self.restartWakeRecognition(after: .zero)
            } else {
                self.finish()
            }
        }
    }

    private func startMicrophone() throws {
        Self.installMicrophoneTap(on: audioEngine.inputNode, forwardingTo: microphoneBufferForwarder) { [weak self] level in
            Task { @MainActor in self?.receiveMicrophoneLevel(level) }
        }
        audioEngine.prepare()
        try audioEngine.start()
    }

    private func restartMicrophoneWhenAudioRouteChanges() {
        let engine = audioEngine
        audioRouteChangeWatcher = Task { [weak self] in
            for await _ in NotificationCenter.default.notifications(named: .AVAudioEngineConfigurationChange, object: engine) {
                guard let self, !Task.isCancelled else { return }
                audioEngine.inputNode.removeTap(onBus: 0)
                try? startMicrophone()
            }
        }
    }

    private func receiveMicrophoneLevel(_ level: Float) {
        guard isListening else { return }
        recentMicrophoneLevels.removeFirst()
        recentMicrophoneLevels.append(level)
    }

    private static func requestMicrophoneAndSpeechPermission() async -> Bool {
        let speechAllowed = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in continuation.resume(returning: status == .authorized) }
        }
        return speechAllowed ? await AVAudioApplication.requestRecordPermission() : false
    }

    private nonisolated static func installMicrophoneTap(
        on inputNode: AVAudioInputNode,
        forwardingTo microphoneBufferForwarder: MicrophoneBufferForwarder,
        reportingLevel: @escaping @Sendable (Float) -> Void
    ) {
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: inputNode.outputFormat(forBus: 0)) { buffer, _ in
            microphoneBufferForwarder.append(buffer)
            reportingLevel(normalizedLoudness(of: buffer))
        }
    }

    private nonisolated static func normalizedLoudness(of buffer: AVAudioPCMBuffer) -> Float {
        guard let samples = buffer.floatChannelData?[0], buffer.frameLength > 0 else { return 0 }
        var sumOfSquares: Float = 0
        for index in 0..<Int(buffer.frameLength) {
            sumOfSquares += samples[index] * samples[index]
        }
        let decibels = 20 * log10(max(sqrt(sumOfSquares / Float(buffer.frameLength)), 0.000_01))
        return min(max((decibels + 50) / 45, 0), 1)
    }

    private nonisolated static func makeRecognitionHandler(
        _ receive: @escaping @MainActor (String?, Bool, Bool) -> Void
    ) -> @Sendable (SFSpeechRecognitionResult?, (any Error)?) -> Void {
        { result, error in
            let text = result?.bestTranscription.formattedString
            let isFinal = result?.isFinal ?? (error != nil)
            let nsError = error as NSError?
            let dictationIsDisabled = nsError?.domain == "kLSRErrorDomain" && nsError?.code == 201
            Task { @MainActor in receive(text, isFinal, dictationIsDisabled) }
        }
    }
}
