import Foundation
import Observation

nonisolated struct ReferencePhoto: Equatable, Sendable {
    let imageData: Data
    let thumbnailData: Data
}

struct TrackedItem: Identifiable, Equatable {
    let id = UUID()
    var name: String
    var symbol: String
    var referencePhoto: ReferencePhoto?
}

@Observable
final class FrontendStore {
    var signedIn = false
    var name = "Alex"
    var email = ""
    var items = FrontendStore.starterItems()

    @discardableResult
    func addItem(name: String, symbol: String, referencePhoto: ReferencePhoto?) -> Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty, let referencePhoto,
              !referencePhoto.imageData.isEmpty, !referencePhoto.thumbnailData.isEmpty else { return false }
        items.append(TrackedItem(name: trimmedName, symbol: symbol, referencePhoto: referencePhoto))
        return true
    }

    func signOut() {
        signedIn = false
        email = ""
        name = "Alex"
        items = Self.starterItems()
    }

    static func starterItems() -> [TrackedItem] {
        [
            TrackedItem(name: "Keys", symbol: "key.fill"),
            TrackedItem(name: "Wallet", symbol: "wallet.bifold.fill"),
            TrackedItem(name: "Phone", symbol: "iphone"),
            TrackedItem(name: "Glasses", symbol: "eyeglasses"),
            TrackedItem(name: "Water bottle", symbol: "waterbottle.fill"),
        ]
    }
}
