import SwiftUI

struct MicrophoneLevelWaveform: View {
    let levels: [Float]

    var body: some View {
        HStack(spacing: 3) {
            ForEach(levels.indices, id: \.self) { index in
                Capsule()
                    .fill(FrontendStyle.accent.opacity(0.45 + 0.55 * Double(levels[index])))
                    .frame(width: 3, height: 4 + 20 * CGFloat(levels[index]))
            }
        }
        .frame(height: 24)
        .animation(.easeOut(duration: 0.1), value: levels)
    }
}

struct LiveTranscriptBubble: View {
    let transcript: String

    var body: some View {
        HStack {
            Spacer(minLength: 48)
            Group {
                if transcript.isEmpty {
                    BouncingListeningDots()
                } else {
                    Text(transcript).font(AppFont.textMedium())
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .background(FrontendStyle.raised, in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(FrontendStyle.accent.opacity(0.6)))
        }
        .animation(.snappy(duration: 0.2), value: transcript)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

struct BouncingListeningDots: View {
    var body: some View {
        TimelineView(.animation) { timeline in
            let seconds = timeline.date.timeIntervalSinceReferenceDate
            HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { dotIndex in
                    let wave = 0.5 + 0.5 * sin(seconds * 6 - Double(dotIndex) * 0.9)
                    Circle()
                        .frame(width: 7, height: 7)
                        .opacity(0.3 + 0.7 * wave)
                        .offset(y: -3 * wave)
                }
            }
            .foregroundStyle(FrontendStyle.accent)
            .frame(height: 22)
        }
    }
}

struct PulsingMicrophoneRing: View {
    let level: Float

    var body: some View {
        Circle()
            .fill(FrontendStyle.red.opacity(0.25))
            .scaleEffect(1 + 0.6 * CGFloat(level))
            .animation(.easeOut(duration: 0.12), value: level)
    }
}
