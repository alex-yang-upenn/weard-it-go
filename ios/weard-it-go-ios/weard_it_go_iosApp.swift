import SwiftUI

@main
struct weard_it_go_iosApp: App {
    @State private var developerSession = DeveloperSession()

    var body: some Scene {
        WindowGroup {
            ContentView(developerSession: developerSession)
                .onOpenURL { developerSession.controller?.handleOpenURL($0) }
        }
    }
}
