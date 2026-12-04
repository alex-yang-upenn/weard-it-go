import MWDATCore
import SwiftUI

struct GlassesStatusView: View {
    let session: DeveloperSession

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if let controller = session.controller {
                    GlassesRecordingPanel(controller: controller, session: session)
                } else {
                    Text("Glasses").font(AppFont.display(40)).padding(.top, 12)
                    ContentUnavailableView("Glasses unavailable", systemImage: "eyeglasses", description: Text(session.configurationError ?? "Starting…"))
                }
            }
            .padding(20)
        }
        .background(FrontendStyle.background)
        .navigationTitle("Glasses").navigationBarTitleDisplayMode(.inline)
    }
}

struct GlassesRecordingPanel: View {
    let controller: GlassesStreamController
    let session: DeveloperSession
    @AppStorage(StreamSettings.Key.backendURL) private var backendURL = StreamSettings().backendURL

    private var isLive: Bool { controller.isRunning && controller.roomStateText == "live" }

    private var status: (title: String, pill: String, color: Color) {
        if isLive { return ("Recording", "Rec", FrontendStyle.red) }
        if controller.isRunning { return ("Starting", "Connecting", FrontendStyle.amber) }
        if controller.activeDeviceName != nil { return ("Ready", "Connected", FrontendStyle.accent) }
        return ("Offline", "No glasses", FrontendStyle.secondaryText)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            MonoCaption(controller.activeDeviceName ?? "Glasses")
            Text(status.title).font(AppFont.display(56)).foregroundStyle(status.color == FrontendStyle.secondaryText ? .primary : status.color)
            StatusPill(text: status.pill, color: status.color)
        }
        .padding(.top, 12)

        if controller.isRunning {
            Group {
                if let preview = controller.preview {
                    Image(uiImage: preview).resizable().scaledToFit()
                } else {
                    FrontendStyle.raised.aspectRatio(4 / 3, contentMode: .fit).overlay { ProgressView() }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .overlay(alignment: .topLeading) {
                if isLive { StatusPill(text: "Live", color: FrontendStyle.red, filled: true).padding(12) }
            }
            .accessibilityLabel("Live view from your glasses")

            Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                GridRow {
                    MetricTile(label: "Frames sent", value: "\(controller.stats.framesPublished)")
                    MetricTile(label: "GPS sent", value: "\(controller.telemetrySentCount)")
                }
                GridRow {
                    MetricTile(label: "Glasses fps", value: String(format: "%.0f", controller.stats.glassesFPS))
                    MetricTile(label: "Upload fps", value: String(format: "%.0f", controller.stats.publishFPS))
                }
            }
        }

        if backendURL.isEmpty {
            Text("Set the backend address in Settings before recording.").font(AppFont.text(15)).foregroundStyle(FrontendStyle.red)
        }
        if let error = controller.errorMessage {
            Text(error).font(AppFont.text(15)).foregroundStyle(FrontendStyle.red)
        }

        if controller.isRunning {
            Button("Stop recording") { controller.stop() }
                .buttonStyle(PrimaryActionStyle(tint: FrontendStyle.red))
        } else {
            Button("Start recording") {
                session.locationTracker.start()
                Task { await controller.start() }
            }
            .buttonStyle(PrimaryActionStyle())
            .disabled(controller.activeDeviceName == nil || backendURL.isEmpty)
        }

        FrontendCard {
            VStack(alignment: .leading, spacing: 14) {
                MonoCaption("Device")
                HStack {
                    Text("Meta AI").font(AppFont.textMedium())
                    Spacer()
                    StatusPill(text: controller.isRegistered ? "Linked" : "Not linked", color: controller.isRegistered ? FrontendStyle.accent : FrontendStyle.secondaryText)
                }
                if !controller.isRegistered {
                    Button("Connect with Meta AI") { Task { await controller.register() } }
                        .buttonStyle(PrimaryActionStyle(tint: FrontendStyle.accent))
                        .disabled(controller.registrationState == .registering)
                }
                #if DEBUG
                Toggle(isOn: Binding(get: { session.mockGlasses.isActive }, set: { _ in session.mockGlasses.toggle() })) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Simulated glasses").font(AppFont.textMedium())
                        Text("Uses this phone’s camera").font(AppFont.text(14)).foregroundStyle(FrontendStyle.secondaryText)
                    }
                }
                .tint(FrontendStyle.accent)
                .disabled(controller.isRunning)
                #endif
            }
        }
    }
}
