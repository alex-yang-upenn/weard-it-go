import SwiftUI

struct SightingChatView: View {
    let chatStore: SightingChatStore
    let voiceAsker: VoiceQuestionAsker
    let userName: String
    let items: [TrackedItem]
    let sightingsStore: ItemSightingsStore
    let openGlasses: () -> Void
    @State private var draft = ""
    @FocusState private var inputFocused: Bool

    var body: some View {
        ScrollViewReader { scrollProxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    if chatStore.turns.isEmpty {
                        FindHomeView(userName: userName, items: items, sightingsStore: sightingsStore, openGlasses: openGlasses, ask: send)
                    }
                    ForEach(chatStore.turns) { turn in
                        ChatTurnView(turn: turn).id(turn.id)
                    }
                    if voiceAsker.listener.isListening {
                        LiveTranscriptBubble(transcript: voiceAsker.listener.transcript)
                    }
                    if chatStore.isThinking {
                        ThinkingRow()
                    }
                    if let errorText = chatStore.errorText ?? voiceAsker.listener.errorText {
                        Text(errorText).font(AppFont.text(15)).foregroundStyle(FrontendStyle.red)
                    }
                    Color.clear.frame(height: 1).id("bottom")
                }
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 12)
            }
            .scrollDismissesKeyboard(.interactively)
            .onTapGesture { inputFocused = false }
            .onChange(of: chatStore.turns.count) { _, _ in
                guard let newestTurn = chatStore.turns.last else { return }
                withAnimation {
                    if newestTurn.role == .assistant {
                        scrollProxy.scrollTo(newestTurn.id, anchor: .top)
                    } else {
                        scrollProxy.scrollTo("bottom", anchor: .bottom)
                    }
                }
            }
            .onChange(of: chatStore.isThinking) { _, isThinking in
                guard isThinking else { return }
                withAnimation { scrollProxy.scrollTo("bottom", anchor: .bottom) }
            }
            .onChange(of: voiceAsker.listener.transcript) { _, _ in
                withAnimation { scrollProxy.scrollTo("bottom", anchor: .bottom) }
            }
            .animation(.snappy(duration: 0.25), value: voiceAsker.listener.isListening)
        }
        .safeAreaInset(edge: .bottom) { inputBar }
        .background(FrontendStyle.background)
        .toolbar {
            if !chatStore.turns.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("New chat", systemImage: "square.and.pencil") { chatStore.startOver() }
                        .disabled(chatStore.isThinking)
                }
            }
        }
        .toolbar(chatStore.turns.isEmpty ? .hidden : .visible, for: .navigationBar)
        .task { await sightingsStore.keepRefreshing() }
        .navigationTitle("Find").navigationBarTitleDisplayMode(.inline)
    }

    private var inputBar: some View {
        HStack(spacing: 10) {
            if voiceAsker.listener.isListening {
                HStack(spacing: 12) {
                    MicrophoneLevelWaveform(levels: voiceAsker.listener.recentMicrophoneLevels)
                    Spacer(minLength: 0)
                    Text("Listening").font(AppFont.text(15)).foregroundStyle(FrontendStyle.secondaryText)
                }
                .padding(.horizontal, 16).padding(.vertical, 10)
                .frame(maxWidth: .infinity, minHeight: 46)
                .background(FrontendStyle.raised, in: RoundedRectangle(cornerRadius: 22))
                .transition(.opacity)
            } else {
                TextField("Where are my keys?", text: $draft, axis: .vertical)
                    .font(AppFont.text())
                    .lineLimit(1...4)
                    .focused($inputFocused)
                    .submitLabel(.send)
                    .onSubmit { send(draft) }
                    .padding(.horizontal, 16).padding(.vertical, 12)
                    .background(FrontendStyle.raised, in: RoundedRectangle(cornerRadius: 22))
            }
            if draftIsEmpty {
                microphoneButton
            } else {
                sendButton
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(FrontendStyle.background)
    }

    private var draftIsEmpty: Bool {
        draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var sendButton: some View {
        Button { send(draft) } label: {
            Image(systemName: "arrow.up").font(.body.weight(.bold)).foregroundStyle(Color.black)
                .frame(width: 44, height: 44)
                .background(FrontendStyle.accent, in: Circle())
        }
        .disabled(chatStore.isThinking)
        .opacity(chatStore.isThinking ? 0.4 : 1)
        .accessibilityLabel("Send")
    }

    private var microphoneButton: some View {
        let listening = voiceAsker.listener.isListening
        let starting = voiceAsker.isStartingToListen && !listening
        return Button {
            inputFocused = false
            Task { await voiceAsker.toggleListening(chatStore: chatStore) }
        } label: {
            Group {
                if starting {
                    ProgressView().tint(Color.black)
                } else {
                    Image(systemName: listening ? "stop.fill" : "mic.fill").font(.body.weight(.bold)).foregroundStyle(Color.black)
                }
            }
                .frame(width: 44, height: 44)
                .background(listening ? FrontendStyle.red : FrontendStyle.accent, in: Circle())
                .background {
                    if listening {
                        PulsingMicrophoneRing(level: voiceAsker.listener.recentMicrophoneLevels.last ?? 0)
                    }
                }
        }
        .disabled((chatStore.isThinking && !listening) || starting)
        .opacity(chatStore.isThinking && !listening ? 0.4 : 1)
        .accessibilityLabel(listening ? "Stop listening" : "Ask out loud")
    }

    private func send(_ text: String) {
        chatStore.send(text)
        inputFocused = false
        draft = ""
        // A vertical TextField re-applies its text after onSubmit, so clear it again once that has happened.
        Task { @MainActor in draft = "" }
    }
}

struct ChatTurnView: View {
    let turn: ChatTurn

    var body: some View {
        switch turn.role {
        case .user:
            HStack {
                Spacer(minLength: 48)
                Text(turn.text).font(AppFont.textMedium())
                    .padding(.horizontal, 16).padding(.vertical, 12)
                    .background(FrontendStyle.raised, in: RoundedRectangle(cornerRadius: 20))
            }
        case .assistant:
            VStack(alignment: .leading, spacing: 12) {
                Text(turn.text).font(AppFont.text(19, relativeTo: .title3))
                if turn.sightings.count > 1 {
                    SightingStack(sightings: turn.sightings)
                } else if let sighting = turn.sightings.first {
                    SightingCard(sighting: sighting)
                }
            }
        }
    }
}

struct ThinkingRow: View {
    var body: some View {
        HStack(spacing: 10) {
            ProgressView()
            Text("Searching").font(AppFont.text(15)).foregroundStyle(FrontendStyle.secondaryText)
        }
    }
}
