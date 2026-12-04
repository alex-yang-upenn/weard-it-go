import SwiftUI

struct ContentView: View {
    let developerSession: DeveloperSession
    @State private var store = FrontendStore()
    @State private var chatStore = SightingChatStore()
    @State private var sightingsStore = ItemSightingsStore()
    @State private var voiceAsker = VoiceQuestionAsker()
    @State private var selectedTab: AppTab = .ask
    @AppStorage("frontend.largerText") private var largerText = false
    @AppStorage("frontend.appearance") private var appearance = AppAppearance.dark
    @AppStorage(StreamSettings.Key.backendURL) private var backendURL = StreamSettings().backendURL
    @Environment(\.dynamicTypeSize) private var systemTextSize
    @Environment(\.scenePhase) private var scenePhase

    enum AppTab: Hashable { case ask, items, glasses, settings }

    var body: some View {
        Group {
            if store.signedIn {
                TabView(selection: $selectedTab) {
                    Tab("Find", systemImage: "magnifyingglass", value: AppTab.ask) {
                        NavigationStack {
                            SightingChatView(chatStore: chatStore, voiceAsker: voiceAsker, userName: store.name, items: store.items, sightingsStore: sightingsStore, openGlasses: openGlasses)
                        }
                    }
                    Tab("My Items", systemImage: "square.stack.fill", value: AppTab.items) {
                        NavigationStack {
                            TrackedItemsView(store: store, sightingsStore: sightingsStore, openGlasses: openGlasses, askAbout: askAbout)
                        }
                    }
                    Tab("Glasses", systemImage: "eyeglasses", value: AppTab.glasses) {
                        NavigationStack {
                            GlassesStatusView(session: developerSession)
                        }
                    }
                    Tab("Settings", systemImage: "gearshape.fill", value: AppTab.settings) {
                        NavigationStack {
                            AccountSettingsView(store: store, developerSession: developerSession, openGlasses: openGlasses)
                        }
                    }
                }
            } else {
                AccountEntryView(store: store)
            }
        }
        .font(AppFont.text())
        .tint(FrontendStyle.accent)
        .preferredColorScheme(appearance.colorScheme)
        .dynamicTypeSize(largerText && systemTextSize < .xxxLarge ? .xxxLarge : systemTextSize)
        .onChange(of: store.signedIn) { _, signedIn in
            selectedTab = .ask
            chatStore.startOver()
            if !signedIn {
                voiceAsker.listener.closeMicrophone()
            }
        }
        .environment(developerSession)
        .task {
            developerSession.prepare()
            developerSession.controller?.onVoiceLaunch = askOutLoud
        }
        .task(id: store.signedIn) {
            guard store.signedIn else { return }
            voiceAsker.onWake = { selectedTab = .ask }
            await voiceAsker.listenForWakeWord(chatStore: chatStore)
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active, store.signedIn, !voiceAsker.isActive, !voiceAsker.listener.isWaitingForWakeWord else { return }
            Task { await voiceAsker.listenForWakeWord(chatStore: chatStore) }
        }
        .task(id: [backendURL] + store.items.map(\.name)) {
            try? await WeardItGoBackendClient()?.replaceTrackedItemNames(store.items.map(\.name))
            await sightingsStore.refresh()
        }
    }

    private func openGlasses() {
        selectedTab = .glasses
    }

    private func askOutLoud() {
        guard store.signedIn, !voiceAsker.isActive else { return }
        selectedTab = .ask
        Task { await voiceAsker.toggleListening(chatStore: chatStore) }
    }

    private func askAbout(_ question: String) {
        selectedTab = .ask
        chatStore.send(question)
    }
}

struct ConnectionIndicator: View {
    let openGlasses: () -> Void
    @Environment(DeveloperSession.self) private var session

    var body: some View {
        let recording = session.controller?.isRunning == true
        let connected = session.controller?.activeDeviceName != nil
        Button(action: openGlasses) {
            StatusPill(
                text: recording ? "Glasses recording" : connected ? "Glasses connected" : "Glasses offline",
                color: recording ? FrontendStyle.red : connected ? FrontendStyle.accent : FrontendStyle.secondaryText
            )
            .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens glasses status and recording controls")
    }
}
