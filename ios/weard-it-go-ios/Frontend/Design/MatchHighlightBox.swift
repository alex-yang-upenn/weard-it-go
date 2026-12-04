import SwiftUI

struct MatchHighlightBox: View {
    let box: [Double]

    var body: some View {
        GeometryReader { geometry in
            if box.count == 4 {
                RoundedRectangle(cornerRadius: 6)
                    .strokeBorder(FrontendStyle.accent, lineWidth: 3)
                    .shadow(color: .black.opacity(0.6), radius: 3)
                    .frame(width: box[2] * geometry.size.width, height: box[3] * geometry.size.height)
                    .offset(x: box[0] * geometry.size.width, y: box[1] * geometry.size.height)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
