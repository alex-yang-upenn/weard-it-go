import SwiftUI

struct ContentView: View {
    let developerSession: DeveloperSession
    @State private var store = FrontendStore()
    @State private var chatStore = SightingChatStore()
    @State private var sightingsStore = ItemSightingsStore()
    @State private var selectedTab: AppTab = .ask
    @AppStorage("frontend.largerText") private var largerText = false
    @AppStorage("frontend.appearance") private var appearance = AppAppearance.dark
    @AppStorage(StreamSettings.Key.backendURL) private var backendURL = StreamSettings().backendURL
    @Environment(\.dynamicTypeSize) private var systemTextSize

    enum AppTab: Hashable { case ask, items, glasses, settings }

    var body: some View {
        Group {
            if store.signedIn {
                TabView(selection: $selectedTab) {
                    Tab("Find", systemImage: "magnifyingglass", value: AppTab.ask) {
                        NavigationStack {
                            SightingChatView(chatStore: chatStore, userName: store.name, items: store.items, sightingsStore: sightingsStore, openGlasses: openGlasses)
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
        .onChange(of: store.signedIn) { _, _ in
            selectedTab = .ask
            chatStore.startOver()
        }
        .environment(developerSession)
        .task { developerSession.prepare() }
        .task(id: [backendURL] + store.items.map(\.name)) {
            try? await WeardItGoBackendClient()?.replaceTrackedItemNames(store.items.map(\.name))
            await sightingsStore.refresh()
        }
    }

    private func openGlasses() {
        selectedTab = .glasses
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
