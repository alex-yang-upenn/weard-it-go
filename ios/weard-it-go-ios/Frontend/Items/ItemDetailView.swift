import MapKit
import SwiftUI

struct ItemDetailView: View {
    let store: FrontendStore
    let sightingsStore: ItemSightingsStore
    let itemID: UUID
    let askAbout: (String) -> Void
    @State private var confirmRemoval = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            if let item = store.items.first(where: { $0.id == itemID }) {
                let sightings = sightingsStore.sightings(for: item.name)
                VStack(alignment: .leading, spacing: 0) {
                    SightingMapHeader(itemName: item.name, sightings: sightings)
                    VStack(alignment: .leading, spacing: 22) {
                        HStack(spacing: 14) {
                            ItemIcon(item: item, size: 56)
                            Text(item.name).font(AppFont.display(34)).lineLimit(2).minimumScaleFactor(0.7)
                        }
                        LastSeenPanel(latestSighting: sightings.first) { sighting in Task { await sightingsStore.dismiss(sighting) } }
                        Button { askAbout("Where did I leave my \(item.name.lowercased())?") } label: {
                            Label("Find it now", systemImage: "magnifyingglass")
                        }
                        .buttonStyle(PrimaryActionStyle())
                        if sightings.count > 1 {
                            Text("History").font(AppFont.heading(24))
                            ForEach(sightings.dropFirst().prefix(20)) { sighting in
                                SightingHistoryRow(sighting: sighting)
                            }
                        }
                        if let photo = item.referencePhoto {
                            Text("Reference photo").font(AppFont.heading(24))
                            ReferencePhotoView(data: photo.imageData)
                                .frame(maxWidth: .infinity).frame(height: 220)
                                .clipShape(RoundedRectangle(cornerRadius: 22))
                                .accessibilityLabel("Reference photo of \(item.name)")
                        }
                        Button("Remove from My Items", role: .destructive) { confirmRemoval = true }
                            .font(AppFont.textMedium())
                            .frame(minHeight: 44)
                            .confirmationDialog("Remove this item?", isPresented: $confirmRemoval, titleVisibility: .visible) {
                                Button("Remove item", role: .destructive) {
                                    store.items.removeAll { $0.id == itemID }
                                    dismiss()
                                }
                                Button("Cancel", role: .cancel) { }
                            }
                    }
                    .padding(20)
                }
            }
        }
        .background(FrontendStyle.background)
        .ignoresSafeArea(edges: .top)
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct SightingMapHeader: View {
    let itemName: String
    let sightings: [ItemSighting]

    var body: some View {
        let located = sightings.filter { $0.coordinates != nil }.prefix(10)
        Group {
            if let latest = located.first?.coordinates {
                Map(initialPosition: .region(MKCoordinateRegion(
                    center: CLLocationCoordinate2D(latitude: latest.latitude, longitude: latest.longitude),
                    latitudinalMeters: 400, longitudinalMeters: 400
                ))) {
                    ForEach(Array(located.enumerated()), id: \.element.id) { index, sighting in
                        if let coordinates = sighting.coordinates {
                            Annotation(index == 0 ? itemName : "", coordinate: CLLocationCoordinate2D(latitude: coordinates.latitude, longitude: coordinates.longitude)) {
                                Circle()
                                    .fill(index == 0 ? SightingFreshness.color(for: sighting.date) : FrontendStyle.secondaryText)
                                    .frame(width: index == 0 ? 18 : 10, height: index == 0 ? 18 : 10)
                                    .overlay(Circle().strokeBorder(Color.black.opacity(0.6), lineWidth: 2))
                            }
                        }
                    }
                }
                .mapStyle(.standard(elevation: .flat, pointsOfInterest: .excludingAll))
            } else {
                LinearGradient(colors: [FrontendStyle.accent.opacity(0.25), FrontendStyle.background], startPoint: .top, endPoint: .bottom)
                    .overlay { Image(systemName: "map").font(.system(size: 44)).foregroundStyle(FrontendStyle.secondaryText) }
            }
        }
        .frame(height: 300)
        .overlay(alignment: .bottom) {
            LinearGradient(colors: [.clear, FrontendStyle.background], startPoint: .top, endPoint: .bottom).frame(height: 70)
        }
    }
}

struct LastSeenPanel: View {
    let latestSighting: ItemSighting?
    let notIt: (ItemSighting) -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            VStack(alignment: .leading, spacing: 14) {
                MonoCaption("Last seen")
                if let latestSighting {
                    let color = SightingFreshness.color(for: latestSighting.date, now: context.date)
                    Text(SightingFreshness.spokenAge(of: latestSighting.date, now: context.date))
                        .font(AppFont.display(46)).foregroundStyle(color)
                    HStack(spacing: 8) {
                        StatusPill(text: latestSighting.statusLabel, color: color)
                        MonoCaption(latestSighting.date.formatted(.dateTime.weekday(.abbreviated).hour().minute()))
                    }
                    FrameImage(path: latestSighting.imagePath, highlight: latestSighting.matchedBox)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .opensFullScreenFrame(path: latestSighting.imagePath, highlight: latestSighting.matchedBox)
                    HStack {
                        if let coordinates = latestSighting.coordinates {
                            MapsLink(coordinates: coordinates)
                        }
                        Spacer()
                        Button("Not it") { notIt(latestSighting) }
                            .font(AppFont.textSemibold(15))
                            .foregroundStyle(FrontendStyle.secondaryText)
                            .frame(minHeight: 44)
                            .accessibilityHint("Hides this photo and shows the next best match")
                    }
                } else {
                    Text("Not seen yet").font(AppFont.display(40)).foregroundStyle(FrontendStyle.secondaryText)
                    Text("Start recording on the Glasses tab and look around. It shows up here when your glasses spot it.")
                        .font(AppFont.text()).foregroundStyle(FrontendStyle.secondaryText)
                }
            }
        }
    }
}

struct SightingHistoryRow: View {
    let sighting: ItemSighting

    var body: some View {
        HStack(spacing: 14) {
            AsyncImage(url: WeardItGoBackendClient()?.imageURL(path: sighting.imagePath)) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                FrontendStyle.raised
            }
            .frame(width: 64, height: 64)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(SightingFreshness.spokenAge(of: sighting.date)).font(AppFont.textSemibold())
                MonoCaption(sighting.statusLabel + " · " + sighting.date.formatted(.dateTime.weekday(.abbreviated).hour().minute()))
            }
            Spacer()
        }
        .padding(12)
        .background(FrontendStyle.surface, in: RoundedRectangle(cornerRadius: 20))
        .accessibilityElement(children: .combine)
        .opensFullScreenFrame(path: sighting.imagePath, highlight: sighting.matchedBox)
    }
}
