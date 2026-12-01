import Foundation
import Observation

@Observable
final class SightingChatStore {
    private(set) var turns: [ChatTurn] = []
    private(set) var isThinking = false
    var errorText: String?

    func send(_ text: String) {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !isThinking else { return }
        guard let client = WeardItGoBackendClient() else {
            errorText = "Set the backend address in Settings."
            return
        }
        turns.append(ChatTurn(role: .user, text: question))
        isThinking = true
        errorText = nil
        Task {
            do {
                let reply = try await client.chat(turns)
                turns.append(ChatTurn(role: .assistant, text: reply.reply, searches: reply.searches, sightings: reply.sightings))
            } catch {
                errorText = "Couldn’t reach your library. \(error.localizedDescription)"
            }
            isThinking = false
        }
    }

    func startOver() {
        guard !isThinking else { return }
        turns = []
        errorText = nil
    }
}
