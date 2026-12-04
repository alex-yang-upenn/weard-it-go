import MWDATCore

final class GlassesVoiceLaunchListener {
    private let voiceInvocations: VoiceInvocationsStream
    private let invocationTokens = ListenerTokenBag()
    private var listeningDeviceID: DeviceIdentifier?

    init(wearables: WearablesInterface, onLaunch: @escaping @MainActor () -> Void) throws {
        voiceInvocations = try VoiceInvocationsStream(wearables: wearables)
        voiceInvocations.invocationsPublisher.listen { invocation in
            guard let launch = invocation as? LaunchApp else { return }
            Task { _ = await launch.responseHandle.sendSuccess(actionOutput: nil) }
            Task { @MainActor in onLaunch() }
        }.store(in: invocationTokens)
    }

    func listen(to deviceID: DeviceIdentifier?) {
        guard deviceID != listeningDeviceID else { return }
        voiceInvocations.stop()
        listeningDeviceID = deviceID
        guard let deviceID else { return }
        try? voiceInvocations.start(deviceIdentifier: deviceID)
    }
}
