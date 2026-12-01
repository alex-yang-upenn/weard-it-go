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
    static let green = adaptive(dark: 0x5EE6A0, light: 0x0F7A4F)
    static let amber = Color(hex: 0xFFB224)
    static let red = Color(hex: 0xFF4D4F)
    static let blue = adaptive(dark: 0x6EA2FF, light: 0x2463EB)
    static let background = adaptive(dark: 0x0B0C0E, light: 0xF3F3EF)
    static let surface = adaptive(dark: 0x17191D, light: 0xFFFFFF)
    static let raised = adaptive(dark: 0x23262C, light: 0xE9E9E4)
    static let hairline = adaptive(dark: 0x2C3037, light: 0xDEDED8)
    static let secondaryText = adaptive(dark: 0x9BA0A8, light: 0x62666D)

    private static func adaptive(dark: UInt32, light: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(Color(hex: traits.userInterfaceStyle == .dark ? dark : light))
        })
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

struct PrimaryActionStyle: ButtonStyle {
    var tint: Color = FrontendStyle.green
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppFont.textSemibold())
            .frame(maxWidth: .infinity, minHeight: 28)
            .padding(15)
            .foregroundStyle(Color.black)
            .background(tint.opacity(enabled ? (configuration.isPressed ? 0.75 : 1) : 0.35), in: RoundedRectangle(cornerRadius: 16))
    }
}

struct FrontendCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content.padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(FrontendStyle.surface, in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(FrontendStyle.hairline))
    }
}
