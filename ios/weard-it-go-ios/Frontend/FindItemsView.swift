import SwiftUI

struct FindItemsView: View {
    let store: FrontendStore
    let openGlasses: () -> Void
    @State private var query = ""
    @State private var submittedQuery: String?
    @State private var showPhotoSearch = false
    @FocusState private var searchFieldFocused: Bool

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 22) {
                ConnectionIndicator(store: store, openGlasses: openGlasses)
                Text("WEAR’D IT GO").font(.caption.weight(.semibold)).tracking(1).foregroundStyle(.secondary)
                Text("Let’s find\nyour things.").font(.largeTitle.bold())
                Text("Look back at what your glasses saw.").foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 10) {
                    Text("What are you looking for?").font(.headline)
                    TextField("Try “my blue water bottle”", text: $query)
                        .focused($searchFieldFocused)
                        .padding(16).background(FrontendStyle.surface, in: RoundedRectangle(cornerRadius: 14))
                        .submitLabel(.search)
                        .onSubmit { search() }
                    Button("Find my item", action: search).buttonStyle(PrimaryActionStyle())
                        .disabled(query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    Button {
                        searchFieldFocused = false
                        showPhotoSearch = true
                    } label: {
                        Label("Search with a photo", systemImage: "photo")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }.buttonStyle(.bordered)
                }
                if let submittedQuery {
                    Text("Possible matches").font(.title2.bold())
                    let results = store.search(submittedQuery)
                    if results.isEmpty {
                        ContentUnavailableView("No matching items", systemImage: "magnifyingglass", description: Text("Try the item’s name or a different description."))
                    } else {
                        itemLinks(results)
                    }
                } else {
                    Text("Your everyday items").font(.title2.bold())
                    itemLinks(Array(store.items.prefix(3)))
                }
                Text("Demo mode · Sample sightings, no backend required.").font(.footnote).foregroundStyle(.secondary)
            }.padding(22)
        }
        .background(FrontendStyle.background)
        .navigationTitle("Find").navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: UUID.self) { ItemDetailView(store: store, itemID: $0) }
        .sheet(isPresented: $showPhotoSearch) { NavigationStack { PhotoSearchView(store: store) } }
    }

    private func search() {
        searchFieldFocused = false
        let value = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if !value.isEmpty { submittedQuery = value }
    }

    private func itemLinks(_ items: [TrackedItem]) -> some View {
        ForEach(items) { item in
            NavigationLink(value: item.id) { ItemRow(item: item) }
                .buttonStyle(.plain)
        }
    }
}

struct PhotoSearchView: View {
    let store: FrontendStore
    @Environment(\.dismiss) private var dismiss
    @State private var photo: ReferencePhoto?
    @State private var loading = false
    @State private var showResults = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Find with a photo").font(.largeTitle.bold())
                Text("Choose a reference photo of the item you’re looking for.").foregroundStyle(.secondary)
                ReferencePhotoPicker(photo: $photo, loading: $loading)
                Text("Demo: image matching isn’t connected yet. This search shows sample matches, regardless of the selected photo.")
                    .font(.footnote).foregroundStyle(.secondary)
                Button("Find matching sightings") { showResults = true }
                    .buttonStyle(PrimaryActionStyle()).disabled(photo == nil || loading)
                if showResults {
                    Text("Sample matches").font(.title2.bold())
                    ForEach(store.items.filter { !$0.sightings.isEmpty }.prefix(2)) { item in
                        NavigationLink(value: item.id) { ItemRow(item: item) }
                            .buttonStyle(.plain)
                    }
                }
            }.padding(22)
        }.background(FrontendStyle.background)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .navigationDestination(for: UUID.self) { ItemDetailView(store: store, itemID: $0) }
            .onChange(of: photo) { _, _ in showResults = false }
    }
}
