import SwiftUI

struct SightingCard: View {
    let sighting: BackendSighting

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            FrontendStyle.raised
                .aspectRatio(3 / 4, contentMode: .fit)
                .overlay { FrameImage(path: sighting.imagePath, highlight: sighting.matchedBox) }
                .clipped()
                .opensFullScreenFrame(path: sighting.imagePath, highlight: sighting.matchedBox)
                .overlay(alignment: .topLeading) {
                    StatusPill(text: SightingFreshness.spokenAge(of: sighting.date), color: SightingFreshness.color(for: sighting.date), filled: true)
                        .padding(12)
                }
            VStack(alignment: .leading, spacing: 10) {
                MonoCaption(sighting.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute()))
                if let coordinates = sighting.coordinates {
                    MapsLink(coordinates: coordinates)
                }
            }
            .padding(16)
        }
        .background(FrontendStyle.surface, in: RoundedRectangle(cornerRadius: 22))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(FrontendStyle.hairline))
    }
}

struct FrameImage: View {
    let path: String
    var highlight: [Double]?

    var body: some View {
        AsyncImage(url: WeardItGoBackendClient()?.imageURL(path: path)) { image in
            image.resizable().scaledToFit()
                .overlay { if let highlight { MatchHighlightBox(box: highlight) } }
        } placeholder: {
            Rectangle().fill(FrontendStyle.raised).aspectRatio(4 / 3, contentMode: .fit).overlay { ProgressView() }
        }
        .accessibilityLabel("What your glasses saw")
    }
}

struct MapsLink: View {
    let coordinates: FrameMetadata.Coordinates

    var body: some View {
        if let mapsURL = URL(string: "https://maps.apple.com/?ll=\(coordinates.latitude),\(coordinates.longitude)&q=Sighting") {
            Link(destination: mapsURL) {
                Label("Open in Maps", systemImage: "map.fill").font(AppFont.textSemibold(15))
            }
            .tint(FrontendStyle.accent)
            .frame(minHeight: 44)
        }
    }
}
