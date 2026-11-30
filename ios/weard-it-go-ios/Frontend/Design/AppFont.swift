import SwiftUI

enum AppFont {
    static func display(_ size: CGFloat, relativeTo style: Font.TextStyle = .largeTitle) -> Font {
        .custom("BricolageGrotesqueDisplay-ExtraBold", size: size, relativeTo: style)
    }

    static func heading(_ size: CGFloat, relativeTo style: Font.TextStyle = .title3) -> Font {
        .custom("BricolageGrotesqueDisplay-Bold", size: size, relativeTo: style)
    }

    static func text(_ size: CGFloat = 17, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("BricolageGrotesqueText-Regular", size: size, relativeTo: style)
    }

    static func textMedium(_ size: CGFloat = 17, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("BricolageGrotesqueText-Medium", size: size, relativeTo: style)
    }

    static func textSemibold(_ size: CGFloat = 17, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("BricolageGrotesqueText-SemiBold", size: size, relativeTo: style)
    }

    static let monoCaption = Font.system(.caption, design: .monospaced).weight(.semibold)
    static let monoFootnote = Font.system(.footnote, design: .monospaced).weight(.medium)
}

struct MonoCaption: View {
    let text: String
    var color: Color = FrontendStyle.secondaryText

    init(_ text: String, color: Color = FrontendStyle.secondaryText) {
        self.text = text
        self.color = color
    }

    var body: some View {
        Text(text.uppercased()).font(AppFont.monoCaption).tracking(0.6).foregroundStyle(color)
    }
}
