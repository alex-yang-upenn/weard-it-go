import SwiftUI

struct MetricTile: View {
    let label: String
    let value: String
    var color: Color = .primary

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            MonoCaption(label)
            Text(value).font(AppFont.display(30, relativeTo: .title)).foregroundStyle(color)
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(FrontendStyle.surface, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(FrontendStyle.hairline))
        .accessibilityElement(children: .combine)
    }
}
