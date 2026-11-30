//
//  ContentView.swift
//  weard-it-go-ios
//
//  Created by Daniel Zhao on 10/9/26.
//

import MWDATCore
import SwiftUI

struct DeveloperToolsView: View {
    @Bindable var controller: GlassesStreamController
    @AppStorage(StreamSettings.Key.backendURL) private var backendURL = StreamSettings().backendURL
    @State private var showSettings = false
    @State private var locationTracker = LocationTracker()
    #if DEBUG
    @State private var mockGlasses = MockGlassesController()
    #endif

    var body: some View {
        NavigationStack {
            List {
                glassesSection
                locationSection
                if controller.isRegistered {
                    streamSection
                    previewSection
                }
            }
            .navigationTitle("Wear'd It Go")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Settings", systemImage: "slider.horizontal.3") { showSettings = true }
                }
                #if DEBUG
                ToolbarItem(placement: .topBarLeading) {
                    Button(mockGlasses.isActive ? "Mock On" : "Mock Off", systemImage: "ladybug") {
                        mockGlasses.toggle()
                    }
                    .tint(mockGlasses.isActive ? .orange : nil)
                    .disabled(controller.isRunning)
                }
                #endif
            }
            #if DEBUG
            .task {
                if MockGlassesController.autoStartRequested {
                    await mockGlasses.autoStart(controller)
                }
            }
            #endif
            .onChange(of: locationTracker.location) { _, location in
                if let location {
                    controller.shareLocation(location)
                }
            }
            .sheet(isPresented: $showSettings) {
                StreamSettingsView(isStreaming: controller.isRunning)
            }
            .alert(
                "Something went wrong",
                isPresented: Binding(
                    get: { controller.errorMessage != nil },
                    set: { if !$0 { controller.errorMessage = nil } }
                )
            ) {
                if controller.needsGlassesAppUpdate {
                    Button("Update in Meta AI") {
                        Task { await controller.openGlassesAppUpdate() }
                    }
                }
                Button("OK", role: .cancel) {
                    controller.errorMessage = nil
                    controller.needsGlassesAppUpdate = false
                }
            } message: {
                Text(controller.errorMessage ?? "")
            }
        }
    }

    // MARK: - Sections

    private var glassesSection: some View {
        Section("Glasses") {
            LabeledContent("Meta AI", value: registrationText)
            LabeledContent("Device", value: controller.activeDeviceName ?? "None nearby")
            if controller.isRegistered {
                Button("Disconnect from Meta AI", role: .destructive) {
                    Task { await controller.unregister() }
                }
            } else {
                Button("Connect with Meta AI") {
                    Task { await controller.register() }
                }
                .disabled(controller.registrationState == .registering)
            }
        }
    }

    private var streamSection: some View {
        Section("Stream") {
            if controller.isRunning {
                Button("Stop Streaming", systemImage: "stop.fill", role: .destructive) {
                    controller.stop()
                }
            } else {
                Button("Start Streaming", systemImage: "dot.radiowaves.left.and.right") {
                    Task { await controller.start() }
                }
                .disabled(controller.activeDeviceName == nil)
            }
            LabeledContent("Session", value: controller.sessionState.description)
            LabeledContent("Camera", value: controller.streamStateText)
            LabeledContent("Backend") {
                VStack(alignment: .trailing) {
                    Text(controller.roomStateText)
                    Text(backendURL.isEmpty ? "Not set — open Settings" : backendURL)
                        .font(.caption)
                        .foregroundStyle(backendURL.isEmpty ? .red : .secondary)
                }
            }
            LabeledContent("Glasses → phone", value: String(format: "%.0f fps", controller.stats.glassesFPS))
            LabeledContent("Phone → LiveKit", value: String(format: "%.0f fps", controller.stats.publishFPS))
            LabeledContent("Frames published", value: "\(controller.stats.framesPublished)")
            LabeledContent("User ID", value: UserIdentity.userID)
        }
    }

    private var locationSection: some View {
        Section("Location") {
            LabeledContent("Status", value: locationTracker.statusText)
            if let loc = locationTracker.location {
                LabeledContent("Coordinates", value: String(format: "%.6f, %.6f", loc.coordinate.latitude, loc.coordinate.longitude))
                LabeledContent("Accuracy", value: String(format: "±%.0f m", loc.horizontalAccuracy))
            }
            LabeledContent("Sent while streaming", value: "\(controller.telemetrySentCount)")
            Button(locationTracker.isRunning ? "Stop Location" : "Start Location") {
                locationTracker.isRunning ? locationTracker.stop() : locationTracker.start()
            }
        }
    }

    @ViewBuilder
    private var previewSection: some View {
        if let image = controller.preview {
            Section {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: 360)
                    .listRowInsets(EdgeInsets())
            } header: {
                Text("Publishing")
            } footer: {
                Text("\(Int(image.size.width))×\(Int(image.size.height))")
            }
        }
    }

    // MARK: - Labels

    private var registrationText: String {
        switch controller.registrationState {
        case .registered: "Connected"
        case .registering: "Connecting…"
        case .available: "Not connected"
        case .unavailable: "Unavailable"
        @unknown default: "Unknown"
        }
    }
}

struct StreamSettingsView: View {
    let isStreaming: Bool
    @Environment(\.dismiss) private var dismiss

    @AppStorage(StreamSettings.Key.backendURL) private var backendURL = StreamSettings().backendURL
    @AppStorage(StreamSettings.Key.sourceResolution) private var sourceResolution = StreamSettings().sourceResolution.rawValue
    @AppStorage(StreamSettings.Key.sourceFrameRate) private var sourceFrameRate = Int(StreamSettings().sourceFrameRate)
    @AppStorage(StreamSettings.Key.outputFrameRate) private var outputFrameRate = StreamSettings().outputFrameRate
    @AppStorage(StreamSettings.Key.maxLongEdge) private var maxLongEdge = StreamSettings().maxLongEdge
    @AppStorage(StreamSettings.Key.maxBitrateKbps) private var maxBitrateKbps = StreamSettings().maxBitrateKbps

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("http://192.168.1.20:8000", text: $backendURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text("Backend")
                } footer: {
                    Text("The backend orchestrator (port 8000). It creates a LiveKit session for each stream.")
                }

                Section {
                    Picker("Resolution", selection: $sourceResolution) {
                        ForEach(StreamSettings.SourceResolution.allCases) { Text($0.label).tag($0.rawValue) }
                    }
                    Picker("Frame rate", selection: $sourceFrameRate) {
                        ForEach(StreamSettings.sourceFrameRates, id: \.self) { Text("\($0) fps").tag(Int($0)) }
                    }
                } header: {
                    Text("Glasses camera")
                } footer: {
                    Text("Lower settings get less Bluetooth compression, so each frame looks better.")
                }

                Section("Sent to LiveKit") {
                    Picker("Frame rate", selection: $outputFrameRate) {
                        ForEach(StreamSettings.outputFrameRates, id: \.self) { Text("\($0.formatted()) fps").tag($0) }
                    }
                    Picker("Max long edge", selection: $maxLongEdge) {
                        ForEach(StreamSettings.longEdges, id: \.self) { Text("\($0) px").tag($0) }
                    }
                    Picker("Max bitrate", selection: $maxBitrateKbps) {
                        ForEach(StreamSettings.bitratesKbps, id: \.self) { Text("\($0) kbps").tag($0) }
                    }
                }

                if isStreaming {
                    Section {
                        Text("Changes apply the next time you start streaming.")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    DeveloperToolsView(controller: GlassesStreamController())
}
