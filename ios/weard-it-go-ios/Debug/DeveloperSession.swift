import MWDATCore
import Observation
import SwiftUI

@Observable
final class DeveloperSession {
    var controller: GlassesStreamController?
    var configurationError: String?
    let locationTracker = LocationTracker()
    #if DEBUG
    let mockGlasses = MockGlassesController()
    #endif

    func prepare() {
        guard controller == nil else { return }
        do {
            try Wearables.configure()
            let controller = GlassesStreamController()
            locationTracker.onLocation = { controller.shareLocation($0) }
            self.controller = controller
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
                #if DEBUG
                DeveloperToolsView(controller: controller, locationTracker: session.locationTracker, mockGlasses: session.mockGlasses)
                #else
                DeveloperToolsView(controller: controller, locationTracker: session.locationTracker)
                #endif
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
    }
}
