import SwiftUI

struct FindHomeView: View {
    let userName: String
    let items: [TrackedItem]
    let sightingsStore: ItemSightingsStore
    let openGlasses: () -> Void
    let ask: (String) -> Void

    private var recentlySeenItems: [(item: TrackedItem, sighting: ItemSighting)] {
        items
            .compactMap { item in sightingsStore.sightings(for: item.name).first.map { (item: item, sighting: $0) } }
            .sorted { $0.sighting.date > $1.sighting.date }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: .now)
        let partOfDay = hour < 12 ? "Good morning" : hour < 18 ? "Good afternoon" : "Good evening"
        return "\(partOfDay), \(userName)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 30) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(greeting).font(AppFont.textMedium()).foregroundStyle(FrontendStyle.secondaryText)
                    Spacer()
                    ConnectionIndicator(openGlasses: openGlasses)
                }
                Text("Where’d it go?").font(AppFont.display(46))
                Text("Ask below, or just say “\(WakePhrase.spoken)”.").font(AppFont.text(17)).foregroundStyle(FrontendStyle.secondaryText)
            }

            VStack(alignment: .leading, spacing: 14) {
                Text("Recently seen").font(AppFont.heading(22))
                if recentlySeenItems.isEmpty {
                    nothingSeenYet
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(recentlySeenItems, id: \.item.id) { entry in
                                RecentlySeenTile(item: entry.item, sighting: entry.sighting) { ask(question(about: entry.item)) }
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                    .padding(.horizontal, -20)
                }
            }

            VStack(alignment: .leading, spacing: 14) {
                Text("Your things").font(AppFont.heading(22))
                WrappingRowLayout(spacing: 8) {
                    ForEach(items) { item in
                        Button { ask(question(about: item)) } label: {
                            Label(item.name, systemImage: item.symbol)
                                .font(AppFont.textMedium(15))
                                .padding(.horizontal, 14).padding(.vertical, 10)
                                .background(FrontendStyle.surface, in: Capsule())
                                .overlay(Capsule().strokeBorder(FrontendStyle.hairline))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(.top, 8)
    }

    private var nothingSeenYet: some View {
        FrontendCard {
            VStack(alignment: .leading, spacing: 12) {
                Image(systemName: "eyeglasses").font(.system(size: 30, weight: .semibold)).foregroundStyle(FrontendStyle.accent)
                Text("Nothing seen yet").font(AppFont.heading(20))
                Text("Put on your glasses and start recording. Your things show up here as soon as they’re spotted.")
                    .font(AppFont.text(15)).foregroundStyle(FrontendStyle.secondaryText)
                Button("Start recording", action: openGlasses).buttonStyle(PrimaryActionStyle())
            }
        }
    }

    private func question(about item: TrackedItem) -> String {
        "Where did I leave my \(item.name.lowercased())?"
    }
}

struct RecentlySeenTile: View {
    let item: TrackedItem
    let sighting: ItemSighting
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .bottomLeading) {
                AsyncImage(url: WeardItGoBackendClient()?.imageURL(path: sighting.imagePath)) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    FrontendStyle.raised
                }
                .frame(width: 168, height: 216)
                .clipped()
                LinearGradient(colors: [.clear, .black.opacity(0.8)], startPoint: .center, endPoint: .bottom)
                VStack(alignment: .leading, spacing: 3) {
                    Text(item.name).font(AppFont.heading(19)).foregroundStyle(.white).lineLimit(2)
                    Text(SightingFreshness.spokenAge(of: sighting.date)).font(AppFont.textMedium(14))
                        .foregroundStyle(SightingFreshness.color(for: sighting.date))
                }
                .padding(14)
            }
            .frame(width: 168, height: 216)
            .clipShape(RoundedRectangle(cornerRadius: 22))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(item.name), seen \(SightingFreshness.spokenAge(of: sighting.date))")
    }
}
