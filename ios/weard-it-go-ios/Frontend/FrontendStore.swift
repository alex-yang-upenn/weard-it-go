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
    var sightings: [ItemSighting]
    var found = false
    var referencePhoto: ReferencePhoto?
}

struct ItemSighting: Identifiable, Equatable {
    let id = UUID()
    var place: String
    var date: Date
}

@Observable
final class FrontendStore {
    var signedIn = false
    var name = "Alex"
    var email = ""
    var connected = true
    var recording = false
    var items = FrontendStore.sampleItems()

    @discardableResult
    func addItem(name: String, symbol: String, referencePhoto: ReferencePhoto?) -> Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty, let referencePhoto,
              !referencePhoto.imageData.isEmpty, !referencePhoto.thumbnailData.isEmpty else { return false }
        items.append(TrackedItem(name: trimmedName, symbol: symbol, sightings: [], referencePhoto: referencePhoto))
        return true
    }

    func disconnect() {
        connected = false
        recording = false
    }

    func signOut() {
        signedIn = false
        email = ""
        name = "Alex"
        items = Self.sampleItems()
        recording = false
    }

    func search(_ query: String) -> [TrackedItem] {
        let words = query.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .filter { !["my", "the", "a", "where", "is", "are", "find", "me", "i", "left"].contains(String($0)) }
        guard !words.isEmpty else { return [] }
        return items.filter { item in
            let text = (item.name + " " + item.sightings.map(\.place).joined(separator: " ")).lowercased()
            return words.contains { text.contains($0) }
        }
    }

    static func sampleItems() -> [TrackedItem] {
        [
            TrackedItem(name: "Keys", symbol: "key.fill", sightings: [
                ItemSighting(place: "On the entry table", date: .now.addingTimeInterval(-720)),
                ItemSighting(place: "On the kitchen counter", date: .now.addingTimeInterval(-86400))
            ]),
            TrackedItem(name: "Wallet", symbol: "wallet.bifold.fill", sightings: [
                ItemSighting(place: "On the kitchen counter", date: .now.addingTimeInterval(-5400))
            ]),
            TrackedItem(name: "Glasses", symbol: "eyeglasses", sightings: [
                ItemSighting(place: "Beside the living room sofa", date: .now.addingTimeInterval(-90000))
            ]),
            TrackedItem(name: "Blue water bottle", symbol: "waterbottle.fill", sightings: [
                ItemSighting(place: "On the desk", date: .now.addingTimeInterval(-10800))
            ]),
            TrackedItem(name: "Bag", symbol: "backpack.fill", sightings: [])
        ]
    }
}
