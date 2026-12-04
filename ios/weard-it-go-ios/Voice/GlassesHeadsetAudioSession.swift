import AVFoundation

enum GlassesHeadsetAudioSession {
    static func activate() throws {
        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.playAndRecord, mode: .default, options: [.allowBluetoothHFP, .defaultToSpeaker])
        try audioSession.setActive(true)
        if let bluetoothHeadsetInput = audioSession.availableInputs?.first(where: { $0.portType == .bluetoothHFP }) {
            try audioSession.setPreferredInput(bluetoothHeadsetInput)
        }
    }
}
