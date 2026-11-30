import SwiftUI

struct TrackedItemsView: View {
    let store: FrontendStore
    let sightingsStore: ItemSightingsStore
    let openGlasses: () -> Void
    let askAbout: (String) -> Void
    @State private var showAddItem = false

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                ConnectionIndicator(openGlasses: openGlasses)
                HStack(alignment: .firstTextBaseline) {
                    Text("My Items").font(AppFont.display(40))
                    Spacer()
                    Text("\(store.items.count)").font(AppFont.display(40)).foregroundStyle(FrontendStyle.secondaryText).monospacedDigit()
                }
                .padding(.top, 12)
                Text("Your glasses watch for these while recording.").font(AppFont.text()).foregroundStyle(FrontendStyle.secondaryText)
                    .padding(.bottom, 8)
                ItemsOverviewMap(items: store.items, sightingsStore: sightingsStore)
                    .padding(.bottom, 8)
                ForEach(store.items) { item in
                    NavigationLink(value: item.id) {
                        ItemRow(item: item, latestSighting: sightingsStore.sightings(for: item.name).first)
                    }
                    .buttonStyle(.plain)
                }
                Button { showAddItem = true } label: { Label("Add an item", systemImage: "plus") }
                    .buttonStyle(PrimaryActionStyle())
                    .padding(.top, 8)
            }
            .padding(20)
        }
        .background(FrontendStyle.background)
        .refreshable { await sightingsStore.refresh() }
        .task { await sightingsStore.keepRefreshing() }
        .toolbar(.hidden, for: .navigationBar)
        .navigationTitle("My Items").navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: UUID.self) { itemID in
            ItemDetailView(store: store, sightingsStore: sightingsStore, itemID: itemID, askAbout: askAbout)
        }
        .sheet(isPresented: $showAddItem) { AddTrackedItemView(store: store) }
    }
}

struct ItemRow: View {
    let item: TrackedItem
    let latestSighting: ItemSighting?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            HStack(spacing: 14) {
                ItemIcon(item: item, size: 52)
                VStack(alignment: .leading, spacing: 5) {
                    Text(item.name).font(AppFont.heading(20)).foregroundStyle(.primary).lineLimit(2)
                    if let latestSighting {
                        MonoCaption(latestSighting.statusLabel, color: SightingFreshness.color(for: latestSighting.date, now: context.date))
                    } else {
                        MonoCaption("Not seen yet")
                    }
                }
                Spacer(minLength: 8)
                if let latestSighting {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(SightingFreshness.compactAge(of: latestSighting.date, now: context.date))
                            .font(AppFont.display(30, relativeTo: .title)).monospacedDigit()
                            .foregroundStyle(SightingFreshness.color(for: latestSighting.date, now: context.date))
                        MonoCaption("ago")
                    }
                }
            }
            .padding(16)
            .background(FrontendStyle.surface, in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(FrontendStyle.hairline))
        }
        .accessibilityElement(children: .combine)
    }
}

struct ItemIcon: View {
    let item: TrackedItem
    let size: CGFloat

    var body: some View {
        Group {
            if let photo = item.referencePhoto {
                ReferencePhotoView(data: photo.thumbnailData, contentMode: .fill)
            } else {
                Image(systemName: item.symbol).font(.system(size: size * 0.42, weight: .semibold)).foregroundStyle(FrontendStyle.accent)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(FrontendStyle.accent.opacity(0.12))
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.28))
        .accessibilityHidden(true)
    }
}

struct AddTrackedItemView: View {
    let store: FrontendStore
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var symbol = "bag.fill"
    @State private var photo: ReferencePhoto?
    @State private var loadingPhoto = false
    private let categories = [("bag.fill", "Bag"), ("key.fill", "Keys"), ("wallet.bifold.fill", "Wallet"), ("eyeglasses", "Glasses"), ("cup.and.saucer.fill", "Cup"), ("waterbottle.fill", "Bottle"), ("shippingbox.fill", "Other")]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("e.g. Clear plastic coffee cup", text: $name).font(AppFont.textMedium())
                } header: {
                    MonoCaption("Describe it")
                } footer: {
                    Text("Your glasses look for exactly this description, so say what it looks like.")
                }
                Section {
                    ReferencePhotoPicker(photo: $photo, loading: $loadingPhoto)
                } header: {
                    MonoCaption("Reference photo · required")
                } footer: {
                    Text("Choose a clear photo of this item. It stays on your phone.")
                }
                Section {
                    Picker("Category", selection: $symbol) {
                        ForEach(categories, id: \.0) { category in
                            Label(category.1, systemImage: category.0).tag(category.0)
                        }
                    }
                } header: {
                    MonoCaption("Icon")
                }
            }
            .scrollContentBackground(.hidden)
            .background(FrontendStyle.background)
            .navigationTitle("Add an item")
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
