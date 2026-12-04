import SwiftUI

@main
struct weard_it_go_iosApp: App {
    @State private var developerSession = DeveloperSession()

    var body: some Scene {
        WindowGroup {
            ContentView(developerSession: developerSession)
                .onOpenURL { url in
                    if !saveBackendURL(fromConnectLink: url) {
                        developerSession.controller?.handleOpenURL(url)
                    }
                }
        }
    }

    private func saveBackendURL(fromConnectLink url: URL) -> Bool {
        guard url.host() == "connect",
              let backendURL = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?.first(where: { $0.name == "backend" })?.value else { return false }
        UserDefaults.standard.set(backendURL, forKey: StreamSettings.Key.backendURL)
        return true
    }
}
