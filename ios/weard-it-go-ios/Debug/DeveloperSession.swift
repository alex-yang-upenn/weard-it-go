import MWDATCore
import Observation
import SwiftUI

@Observable
final class DeveloperSession {
    var controller: GlassesStreamController?
    var configurationError: String?

    func prepare() {
        guard controller == nil else { return }
        do {
            try Wearables.configure()
            controller = GlassesStreamController()
            configurationError = nil
        } catch {
            configurationError = "The Wearables SDK could not start: \(error). Check the SDK configuration in Info.plist. The frontend demo can still be used."
        }
    }
}

struct DeveloperToolsHost: View {
    let session: DeveloperSession

    var body: some View {
        Group {
            if let controller = session.controller {
                DeveloperToolsView(controller: controller)
            } else {
                ContentUnavailableView {
                    Label("Developer tools unavailable", systemImage: "eyeglasses")
                } description: {
                    Text(session.configurationError ?? "Preparing device tools…")
                } actions: {
                    Button("Try again") { session.prepare() }
                }
            }
        }
        .task { session.prepare() }
        .onDisappear { session.controller?.stop() }
    }
}
