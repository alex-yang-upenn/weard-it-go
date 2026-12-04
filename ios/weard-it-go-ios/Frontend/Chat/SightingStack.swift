import SwiftUI

struct SightingStack: View {
    let sightings: [BackendSighting]
    @State private var frontIndex = 0
    @State private var dragOffset: CGSize = .zero

    private static let visibleDepth = 3
    private static let swipeDistance: CGFloat = 90

    var body: some View {
        VStack(spacing: 14) {
            ZStack(alignment: .top) {
                ForEach(Array(sightings.enumerated()), id: \.element.id) { index, sighting in
                    let depth = (index - frontIndex + sightings.count) % sightings.count
                    if depth < Self.visibleDepth {
                        card(sighting, depth: depth)
                    }
                }
            }
            .padding(.top, CGFloat(min(sightings.count, Self.visibleDepth) - 1) * 12)
            HStack(spacing: 6) {
                ForEach(sightings.indices, id: \.self) { index in
                    Capsule()
                        .fill(index == frontIndex ? FrontendStyle.accent : FrontendStyle.hairline)
                        .frame(width: index == frontIndex ? 18 : 7, height: 7)
                }
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement()
            .accessibilityLabel("Photo \(frontIndex + 1) of \(sightings.count)")
            .accessibilityAdjustableAction { direction in
                withAnimation(.snappy) { step(direction == .increment ? 1 : -1) }
            }
        }
    }

    private func card(_ sighting: BackendSighting, depth: Int) -> some View {
        let isFront = depth == 0
        return SightingCard(sighting: sighting)
            .overlay {
                RoundedRectangle(cornerRadius: 22).fill(.black.opacity(Double(depth) * 0.18)).allowsHitTesting(false)
            }
            .scaleEffect(1 - CGFloat(depth) * 0.06, anchor: .top)
            .offset(y: CGFloat(depth) * -12)
            .offset(isFront ? dragOffset : .zero)
            .rotationEffect(.degrees(isFront ? Double(dragOffset.width / 22) : 0), anchor: .bottom)
            .zIndex(Double(Self.visibleDepth - depth))
            .allowsHitTesting(isFront)
            .simultaneousGesture(isFront ? swipe : nil)
            .animation(.snappy(duration: 0.3), value: frontIndex)
    }

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 15)
            .onChanged { value in
                guard abs(value.translation.width) > abs(value.translation.height) else { return }
                dragOffset = CGSize(width: value.translation.width, height: 0)
            }
            .onEnded { value in
                let distance = abs(value.predictedEndTranslation.width) > abs(value.translation.width)
                    ? value.predictedEndTranslation.width : value.translation.width
                withAnimation(.snappy(duration: 0.3)) {
                    if abs(dragOffset.width) > 0, abs(distance) > Self.swipeDistance {
                        step(distance < 0 ? 1 : -1)
                    }
                    dragOffset = .zero
                }
            }
    }

    private func step(_ amount: Int) {
        frontIndex = (frontIndex + amount + sightings.count) % sightings.count
    }
}
