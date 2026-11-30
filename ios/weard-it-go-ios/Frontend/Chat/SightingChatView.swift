import SwiftUI

struct SightingChatView: View {
    let chatStore: SightingChatStore
    let userName: String
    let items: [TrackedItem]
    let sightingsStore: ItemSightingsStore
    let openGlasses: () -> Void
    @State private var draft = ""
    @FocusState private var inputFocused: Bool

    var body: some View {
        ScrollViewReader { scrollProxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 22) {
                    if chatStore.turns.isEmpty {
                        FindHomeView(userName: userName, items: items, sightingsStore: sightingsStore, openGlasses: openGlasses, ask: send)
                    }
                    ForEach(chatStore.turns) { turn in
                        ChatTurnView(turn: turn)
                    }
                    if chatStore.isThinking {
                        ThinkingRow()
                    }
                    if let errorText = chatStore.errorText {
                        Text(errorText).font(AppFont.text(15)).foregroundStyle(FrontendStyle.red)
                    }
                    Color.clear.frame(height: 1).id("bottom")
                }
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 12)
            }
            .scrollDismissesKeyboard(.interactively)
            .onTapGesture { inputFocused = false }
            .onChange(of: chatStore.turns.count) { _, _ in
                withAnimation { scrollProxy.scrollTo("bottom", anchor: .bottom) }
            }
            .onChange(of: chatStore.isThinking) { _, _ in
                withAnimation { scrollProxy.scrollTo("bottom", anchor: .bottom) }
            }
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
            TextField("Where are my keys?", text: $draft, axis: .vertical)
                .font(AppFont.text())
                .lineLimit(1...4)
                .focused($inputFocused)
                .submitLabel(.send)
                .onSubmit { send(draft) }
                .padding(.horizontal, 16).padding(.vertical, 12)
                .background(FrontendStyle.raised, in: RoundedRectangle(cornerRadius: 22))
            Button { send(draft) } label: {
                Image(systemName: "arrow.up").font(.body.weight(.bold)).foregroundStyle(Color.black)
                    .frame(width: 44, height: 44)
                    .background(FrontendStyle.accent, in: Circle())
            }
            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || chatStore.isThinking)
            .opacity(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || chatStore.isThinking ? 0.4 : 1)
            .accessibilityLabel("Send")
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(FrontendStyle.background)
    }

    private func send(_ text: String) {
        chatStore.send(text)
        draft = ""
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
                ForEach(turn.sightings) { sighting in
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
