import SwiftUI

struct TrackedItemsView: View {
    let store: FrontendStore
    let openGlasses: () -> Void
    @State private var showAddItem = false

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 18) {
                ConnectionIndicator(store: store, openGlasses: openGlasses)
                Text("My Items").font(.largeTitle.bold())
                Text("Saved things and their latest sightings.").foregroundStyle(.secondary)
                ForEach(store.items) { item in
                    NavigationLink(value: item.id) { ItemRow(item: item) }.buttonStyle(.plain)
                }
                Button { showAddItem = true } label: { Label("Add an item", systemImage: "plus") }
                    .buttonStyle(PrimaryActionStyle())
                Text("Demo items are kept for this session and reset when you sign out.").font(.footnote).foregroundStyle(.secondary)
            }.padding(22)
        }.background(FrontendStyle.background)
            .navigationTitle("My Items").navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: UUID.self) { ItemDetailView(store: store, itemID: $0) }
            .sheet(isPresented: $showAddItem) { AddTrackedItemView(store: store) }
    }
}

struct AddTrackedItemView: View {
    let store: FrontendStore
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var symbol = "bag.fill"
    @State private var photo: ReferencePhoto?
    @State private var loadingPhoto = false
    private let categories = [("bag.fill", "Bag"), ("key.fill", "Keys"), ("wallet.bifold.fill", "Wallet"), ("eyeglasses", "Glasses"), ("waterbottle.fill", "Bottle"), ("shippingbox.fill", "Other")]

    var body: some View {
        NavigationStack {
            Form {
                Section("Item name") { TextField("e.g. Blue water bottle", text: $name) }
                Section {
                    ReferencePhotoPicker(photo: $photo, loading: $loadingPhoto)
                } header: {
                    Text("Reference photo · required")
                } footer: {
                    Text("Choose a clear photo of this item to help identify it later. It stays in this demo session; nothing is uploaded yet.")
                }
                Section("Icon") {
                    Picker("Category", selection: $symbol) {
                        ForEach(categories, id: \.0) { category in
                            Label(category.1, systemImage: category.0).tag(category.0)
                        }
                    }
                }
                Section { Text("Your new item starts with no sightings. This demo doesn’t analyze live footage.").foregroundStyle(.secondary) }
            }.navigationTitle("Add an item")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            if store.addItem(name: name, symbol: symbol, referencePhoto: photo) {
                                dismiss()
                            }
                        }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || photo == nil || loadingPhoto)
                    }
                }
        }
    }
}

struct ItemDetailView: View {
    let store: FrontendStore
    let itemID: UUID
    @State private var confirmRemoval = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            if let item = store.items.first(where: { $0.id == itemID }) {
                VStack(alignment: .leading, spacing: 22) {
                    Text(item.name).font(.largeTitle.bold())
                    if let photo = item.referencePhoto {
                        Text("Reference photo").font(.headline)
                        ReferencePhotoView(data: photo.imageData)
                            .frame(maxWidth: .infinity).frame(height: 240)
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                            .accessibilityLabel("Reference photo of \(item.name)")
                    }
                    if let sighting = item.sightings.first {
                        Text("LAST SEEN · SAMPLE SIGHTING").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        Text(sighting.place).font(.title2.bold())
                        Text(sighting.date.formatted(date: .abbreviated, time: .shortened)).foregroundStyle(.secondary)
                        FrontendCard {
                            VStack(spacing: 16) {
                                Image(systemName: item.symbol).font(.system(size: 54)).foregroundStyle(FrontendStyle.green).accessibilityHidden(true)
                                Text("Scene photo unavailable in demo").font(.subheadline).foregroundStyle(.secondary)
                            }.frame(maxWidth: .infinity).padding(.vertical, 30)
                        }
                        Text("This is a previous sighting. Your item may have moved.").foregroundStyle(.secondary)
                        Button(item.found ? "Mark as still looking" : "I found it") {
                            if let index = store.items.firstIndex(where: { $0.id == itemID }) { store.items[index].found.toggle() }
                        }.buttonStyle(PrimaryActionStyle())
                        if item.found { Label("Marked as found", systemImage: "checkmark.circle.fill").foregroundStyle(FrontendStyle.green) }
                        if item.sightings.count > 1 {
                            Text("Earlier sightings").font(.title2.bold())
                            ForEach(item.sightings.dropFirst()) { earlier in
                                FrontendCard {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text(earlier.place).font(.headline)
                                        Text(earlier.date.formatted(date: .abbreviated, time: .shortened)).foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    } else {
                        ContentUnavailableView("No sightings yet", systemImage: item.symbol, description: Text("This item is saved. A sighting will appear here when one is available."))
                    }
                    Button("Remove from My Items", role: .destructive) { confirmRemoval = true }
                        .frame(minHeight: 44)
                        .confirmationDialog("Remove this saved item?", isPresented: $confirmRemoval, titleVisibility: .visible) {
                            Button("Remove item", role: .destructive) {
                                store.items.removeAll { $0.id == itemID }
                                dismiss()
                            }
                            Button("Cancel", role: .cancel) { }
                        }
                }.padding(22)
            }
        }.background(FrontendStyle.background)
            .navigationTitle("Item details").navigationBarTitleDisplayMode(.inline)
    }
}
