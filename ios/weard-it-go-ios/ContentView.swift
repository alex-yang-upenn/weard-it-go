import SwiftUI

struct ContentView: View {
    let developerSession: DeveloperSession
    @State private var store = FrontendStore()
    @State private var selectedTab: AppTab = .find
    @AppStorage("frontend.largerText") private var largerText = false
    @AppStorage("frontend.appearance") private var appearance = AppAppearance.system
    @Environment(\.dynamicTypeSize) private var systemTextSize

    enum AppTab: Hashable { case find, items, glasses, settings }

    var body: some View {
        Group {
            if store.signedIn {
                TabView(selection: $selectedTab) {
                    NavigationStack {
                        FindItemsView(store: store, openGlasses: { selectedTab = .glasses })
                    }.tabItem { Label("Find", systemImage: "magnifyingglass") }.tag(AppTab.find)
                    NavigationStack {
                        TrackedItemsView(store: store, openGlasses: { selectedTab = .glasses })
                    }.tabItem { Label("My Items", systemImage: "square.stack") }.tag(AppTab.items)
                    NavigationStack {
                        GlassesStatusView(store: store)
                    }.tabItem { Label("Glasses", systemImage: "eyeglasses") }.tag(AppTab.glasses)
                    NavigationStack {
                        AccountSettingsView(store: store, developerSession: developerSession, openGlasses: { selectedTab = .glasses })
                    }.tabItem { Label("Settings", systemImage: "gearshape") }.tag(AppTab.settings)
                }
            } else {
                AccountEntryView(store: store)
            }
        }
        .tint(FrontendStyle.green)
        .preferredColorScheme(appearance.colorScheme)
        .dynamicTypeSize(largerText && systemTextSize < .xxxLarge ? .xxxLarge : systemTextSize)
        .onChange(of: store.signedIn) { _, _ in selectedTab = .find }
    }
}

struct ConnectionIndicator: View {
    let store: FrontendStore
    let openGlasses: () -> Void
    var body: some View {
        Button(action: openGlasses) {
            Label(
                store.connected ? (store.recording ? "Glasses recording" : "Glasses connected") : "Glasses not connected",
                systemImage: store.connected && store.recording ? "record.circle" : "eyeglasses"
            )
                .font(.subheadline)
                .padding(.horizontal, 12).padding(.vertical, 10)
                .frame(minHeight: 44)
                .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(FrontendStyle.green.opacity(0.35)))
        }
        .accessibilityHint("Opens glasses status and recording controls")
    }
}
