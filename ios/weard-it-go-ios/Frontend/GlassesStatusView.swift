import SwiftUI

struct GlassesStatusView: View {
    @Bindable var store: FrontendStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Text("Your glasses").font(.largeTitle.bold())
                Text("Connection and recording at a glance.").foregroundStyle(.secondary)
                FrontendCard {
                    VStack(spacing: 14) {
                        Image(systemName: "eyeglasses").font(.system(size: 64)).foregroundStyle(FrontendStyle.green).accessibilityHidden(true)
                        Text("My glasses").font(.title2.bold())
                        Text("Demo device · simulated status").font(.subheadline).foregroundStyle(.secondary)
                    }.frame(maxWidth: .infinity).padding(.vertical, 20)
                }
                FrontendCard {
                    VStack(alignment: .leading, spacing: 18) {
                        Label(store.connected ? "Connected to your phone" : "Not connected", systemImage: store.connected ? "checkmark.circle.fill" : "xmark.circle")
                            .font(.headline)
                        Label(store.connected && store.recording ? "Recording now" : store.connected ? "Recording paused" : "Not recording", systemImage: store.connected && store.recording ? "record.circle" : "pause.circle")
                            .font(.title2.bold())
                        Text(store.recording ? "Demo recording is on. No video is being captured." : "New sightings are not being captured. You can still search saved items.")
                            .foregroundStyle(.secondary)
                        Button(store.connected ? (store.recording ? "Pause recording" : "Resume recording") : "Connect glasses") {
                            if store.connected { store.recording.toggle() } else { store.connected = true }
                        }.buttonStyle(PrimaryActionStyle())
                    }
                }
                Text("Recording & privacy").font(.title2.bold())
                Text("Pause whenever you need. Reconnecting leaves recording paused until you resume it.").foregroundStyle(.secondary)
                if store.connected {
                    Button("Disconnect demo glasses") { store.disconnect() }.frame(minHeight: 44)
                }
                Text("Real glasses and streaming controls are available in Settings → Developer tools in development builds.").font(.footnote).foregroundStyle(.secondary)
            }.padding(22)
        }.background(FrontendStyle.background)
            .navigationTitle("Glasses").navigationBarTitleDisplayMode(.inline)
    }
}
