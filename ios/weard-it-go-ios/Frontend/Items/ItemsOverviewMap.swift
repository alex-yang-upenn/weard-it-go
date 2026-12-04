import MapKit
import SwiftUI

struct ItemsOverviewMap: View {
    let items: [TrackedItem]
    let sightingsStore: ItemSightingsStore

    private struct LocatedItem {
        let item: TrackedItem
        let sighting: ItemSighting
        let coordinate: CLLocationCoordinate2D
    }

    private struct MapPin: Identifiable {
        let id: String
        let locatedItems: [LocatedItem]
        var coordinate: CLLocationCoordinate2D { locatedItems[0].coordinate }
        var newestDate: Date { locatedItems.map(\.sighting.date).max() ?? .distantPast }
    }

    private static let pinGroupingDegrees = 0.0005
    private static let minimumSpanDegrees = 0.004

    private var pins: [MapPin] {
        let locatedItems: [LocatedItem] = items.compactMap { item in
            guard let sighting = sightingsStore.sightings(for: item.name).first(where: { $0.coordinates != nil }),
                  let coordinates = sighting.coordinates else { return nil }
            return LocatedItem(item: item, sighting: sighting, coordinate: CLLocationCoordinate2D(latitude: coordinates.latitude, longitude: coordinates.longitude))
        }
        let grouped = Dictionary(grouping: locatedItems) { located in
            "\(Int(located.coordinate.latitude / Self.pinGroupingDegrees)),\(Int(located.coordinate.longitude / Self.pinGroupingDegrees))"
        }
        return grouped.map { key, group in
            MapPin(id: key, locatedItems: group.sorted { $0.sighting.date > $1.sighting.date })
        }
    }

    private func region(fitting pins: [MapPin]) -> MKCoordinateRegion {
        let latitudes = pins.map(\.coordinate.latitude)
        let longitudes = pins.map(\.coordinate.longitude)
        let center = CLLocationCoordinate2D(
            latitude: (latitudes.min()! + latitudes.max()!) / 2,
            longitude: (longitudes.min()! + longitudes.max()!) / 2
        )
        let span = MKCoordinateSpan(
            latitudeDelta: max((latitudes.max()! - latitudes.min()!) * 1.6, Self.minimumSpanDegrees),
            longitudeDelta: max((longitudes.max()! - longitudes.min()!) * 1.6, Self.minimumSpanDegrees)
        )
        return MKCoordinateRegion(center: center, span: span)
    }

    var body: some View {
        let pins = pins
        if !pins.isEmpty {
            Map(initialPosition: .region(region(fitting: pins))) {
                ForEach(pins) { pin in
                    Annotation(pin.locatedItems.map(\.item.name).joined(separator: ", "), coordinate: pin.coordinate) {
                        pinMarker(pin)
                    }
                }
            }
            .mapStyle(.standard(elevation: .flat, pointsOfInterest: .excludingAll))
            .frame(height: 260)
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(FrontendStyle.hairline))
        }
    }

    @ViewBuilder
    private func pinMarker(_ pin: MapPin) -> some View {
        let color = SightingFreshness.color(for: pin.newestDate)
        if pin.locatedItems.count == 1, let only = pin.locatedItems.first {
            NavigationLink(value: only.item.id) {
                Image(systemName: only.item.symbol)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.black)
                    .frame(width: 34, height: 34)
                    .background(color, in: Circle())
                    .overlay(Circle().strokeBorder(Color.black.opacity(0.5), lineWidth: 2))
            }
            .accessibilityLabel("\(only.item.name), seen \(SightingFreshness.spokenAge(of: only.sighting.date))")
        } else {
            Text("\(pin.locatedItems.count)")
                .font(AppFont.heading(16)).monospacedDigit()
                .foregroundStyle(Color.black)
                .frame(width: 38, height: 38)
                .background(color, in: Circle())
                .overlay(Circle().strokeBorder(Color.black.opacity(0.5), lineWidth: 2))
                .accessibilityLabel("\(pin.locatedItems.count) items here")
        }
    }
}
