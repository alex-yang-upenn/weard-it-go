import Foundation

@main
struct FrontendStoreChecks {
    static func main() {
        let store = FrontendStore()
        let starterCount = store.items.count
        let photo = ReferencePhoto(imageData: Data([1, 2]), thumbnailData: Data([3]))
        assert(!store.addItem(name: "Umbrella", symbol: "umbrella", referencePhoto: nil))
        assert(!store.addItem(name: "  ", symbol: "umbrella", referencePhoto: photo))
        assert(!store.addItem(name: "Umbrella", symbol: "umbrella", referencePhoto: ReferencePhoto(imageData: Data(), thumbnailData: Data())))
        assert(store.addItem(name: "  Umbrella  ", symbol: "umbrella", referencePhoto: photo))
        assert(store.items.last?.referencePhoto == photo)
        assert(store.items.last?.name == "Umbrella")
        store.signedIn = true
        store.email = "demo@example.com"
        store.signOut()
        assert(!store.signedIn && store.email.isEmpty && store.items.count == starterCount)
        print("Passed required reference photos, item creation, and sign-out checks.")
    }
}
