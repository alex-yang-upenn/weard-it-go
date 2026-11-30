import SwiftUI

enum AppAppearance: String, CaseIterable, Identifiable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"

    var id: String { rawValue }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

enum FrontendStyle {
    static let green = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.48, green: 0.84, blue: 0.66, alpha: 1)
            : UIColor(red: 0.10, green: 0.41, blue: 0.31, alpha: 1)
    })
    static let buttonGreen = Color(red: 0.10, green: 0.41, blue: 0.31)
    static let background = Color(uiColor: .systemGroupedBackground)
    static let surface = Color(uiColor: .secondarySystemGroupedBackground)
}

struct PrimaryActionStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 28)
            .padding(14)
            .foregroundStyle(.white)
            .background(FrontendStyle.buttonGreen.opacity(enabled ? (configuration.isPressed ? 0.8 : 1) : 0.45), in: RoundedRectangle(cornerRadius: 16))
    }
}

struct FrontendCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content.padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(FrontendStyle.surface, in: RoundedRectangle(cornerRadius: 18))
    }
}

struct ItemRow: View {
    let item: TrackedItem
    var body: some View {
        HStack(spacing: 14) {
            if let photo = item.referencePhoto {
                ReferencePhotoView(data: photo.thumbnailData, contentMode: .fill)
                    .frame(width: 48, height: 48)
                    .clipShape(RoundedRectangle(cornerRadius: 13))
                    .accessibilityHidden(true)
            } else {
                Image(systemName: item.symbol).font(.title2).foregroundStyle(FrontendStyle.green)
                    .frame(width: 48, height: 48)
                    .background(FrontendStyle.green.opacity(0.09), in: RoundedRectangle(cornerRadius: 13))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text(item.name).font(.headline).foregroundStyle(.primary)
                if let sighting = item.sightings.first {
                    Text(sighting.place).font(.subheadline).foregroundStyle(.secondary)
                    Text(sighting.date, style: .relative).font(.caption).foregroundStyle(.secondary)
                } else {
                    Text("No sightings yet").font(.subheadline).foregroundStyle(.secondary)
                }
                if item.found { Label("Found", systemImage: "checkmark.circle.fill").font(.caption).foregroundStyle(FrontendStyle.green) }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary).accessibilityHidden(true)
        }
        .padding(16)
        .background(FrontendStyle.surface, in: RoundedRectangle(cornerRadius: 18))
        .accessibilityElement(children: .combine)
    }
}
