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
        let latestSightingsByItemName = Dictionary(grouping: sightings, by: \.label)
        if latestSightingsByItemName != sightingsByItemName {
            sightingsByItemName = latestSightingsByItemName
        }
        if !hasLoaded {
            hasLoaded = true
        }
    }

    func dismiss(_ sighting: ItemSighting) async {
        sightingsByItemName[sighting.label]?.removeAll { $0.frameID == sighting.frameID }
        try? await WeardItGoBackendClient()?.dismissSighting(itemName: sighting.label, frameID: sighting.frameID)
        await refresh()
    }

    func keepRefreshing() async {
        while !Task.isCancelled {
            await refresh()
            try? await Task.sleep(for: .seconds(1))
        }
    }
}
