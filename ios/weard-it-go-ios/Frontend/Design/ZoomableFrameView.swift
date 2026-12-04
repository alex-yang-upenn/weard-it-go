import SwiftUI

struct ZoomableFrameView: View {
    let path: String
    let highlight: [Double]?
    @Environment(\.dismiss) private var dismiss
    @State private var scale: CGFloat = 1
    @State private var scaleAtGestureStart: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var offsetAtGestureStart: CGSize = .zero

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            FrameImage(path: path, highlight: highlight)
                .scaleEffect(scale)
                .offset(offset)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(magnification.simultaneously(with: panning))
                .onTapGesture(count: 2) { withAnimation(.snappy) { scale > 1 ? resetZoom() : zoom(to: 2.5) } }
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.body.weight(.bold)).foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.black.opacity(0.55), in: Circle())
            }
            .padding(16)
            .accessibilityLabel("Close photo")
        }
    }

    private var magnification: some Gesture {
        MagnifyGesture()
            .onChanged { value in scale = min(max(scaleAtGestureStart * value.magnification, 1), 6) }
            .onEnded { _ in
                scaleAtGestureStart = scale
                if scale == 1 { withAnimation(.snappy) { resetZoom() } }
            }
    }

    private var panning: some Gesture {
        DragGesture()
            .onChanged { value in
                guard scale > 1 else { return }
                offset = CGSize(
                    width: offsetAtGestureStart.width + value.translation.width,
                    height: offsetAtGestureStart.height + value.translation.height
                )
            }
            .onEnded { _ in offsetAtGestureStart = offset }
    }

    private func zoom(to newScale: CGFloat) {
        scale = newScale
        scaleAtGestureStart = newScale
    }

    private func resetZoom() {
        zoom(to: 1)
        offset = .zero
        offsetAtGestureStart = .zero
    }
}

struct FullScreenFrameOpener: ViewModifier {
    let path: String
    let highlight: [Double]?
    @State private var isShowingFullScreen = false

    func body(content: Content) -> some View {
        content
            .contentShape(Rectangle())
            .onTapGesture { isShowingFullScreen = true }
            .fullScreenCover(isPresented: $isShowingFullScreen) { ZoomableFrameView(path: path, highlight: highlight) }
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("Opens the photo full screen")
    }
}

extension View {
    func opensFullScreenFrame(path: String, highlight: [Double]?) -> some View {
        modifier(FullScreenFrameOpener(path: path, highlight: highlight))
    }
}
