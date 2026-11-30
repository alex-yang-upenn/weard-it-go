import Foundation
import Observation

@Observable
final class ItemSightingsStore {
    private(set) var sightingsByItemName: [String: [ItemSighting]] = [:]
    private(set) var hasLoaded = false

    func sightings(for itemName: String) -> [ItemSighting] {
        sightingsByItemName[itemName] ?? []
    }

    func refresh() async {
        guard let client = WeardItGoBackendClient(),
              let sightings = try? await client.recentItemSightings() else { return }
        sightingsByItemName = Dictionary(grouping: sightings, by: \.label)
        hasLoaded = true
    }

    func keepRefreshing() async {
        while !Task.isCancelled {
            await refresh()
            try? await Task.sleep(for: .seconds(15))
        }
    }
}
