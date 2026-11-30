import Foundation

@main
struct FrontendStoreChecks {
    static func main() {
        let store = FrontendStore()
        assert(store.search("Where are my keys?").map(\.name) == ["Keys"])
        assert(store.search("my blue water bottle").map(\.name) == ["Blue water bottle"])
        assert(store.search("where is my").isEmpty)
        assert(store.search("umbrella").isEmpty)
        store.recording = true
        store.disconnect()
        assert(!store.connected && !store.recording)
        store.connected = true
        assert(!store.recording)
        let photo = ReferencePhoto(imageData: Data([1, 2]), thumbnailData: Data([3]))
        assert(!store.addItem(name: "Umbrella", symbol: "umbrella", referencePhoto: nil))
        assert(!store.addItem(name: "  ", symbol: "umbrella", referencePhoto: photo))
        assert(!store.addItem(name: "Umbrella", symbol: "umbrella", referencePhoto: ReferencePhoto(imageData: Data(), thumbnailData: Data())))
        assert(store.addItem(name: "  Umbrella  ", symbol: "umbrella", referencePhoto: photo))
        assert(store.items.last?.referencePhoto == photo)
        assert(store.items.last?.name == "Umbrella")
        assert(store.search("umbrella").count == 1)
        store.signedIn = true
        store.email = "demo@example.com"
        store.signOut()
        assert(!store.signedIn && store.email.isEmpty && store.search("umbrella").isEmpty)
        print("Passed mock search, required reference photos, item creation, disconnect/reconnect, and sign-out checks.")
    }
}
