import SwiftUI

struct StatusPill: View {
    let text: String
    let color: Color
    var filled = false

    var body: some View {
        HStack(spacing: 6) {
            if !filled {
                Circle().fill(color).frame(width: 7, height: 7)
            }
            Text(text.uppercased()).font(AppFont.monoCaption).tracking(0.6)
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .foregroundStyle(filled ? Color.black : color)
        .background(filled ? color : color.opacity(0.14), in: Capsule())
    }
}
