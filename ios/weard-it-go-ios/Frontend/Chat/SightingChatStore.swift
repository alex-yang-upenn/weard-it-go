import Foundation
import Observation

@Observable
final class SightingChatStore {
    private(set) var turns: [ChatTurn] = []
    private(set) var isThinking = false
    var errorText: String?

    func send(_ text: String, onAnswer: ((String) -> Void)? = nil) {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty else { return }
        guard !isThinking else {
            onAnswer?("Hang on, I’m still looking.")
            return
        }
        guard let client = WeardItGoBackendClient() else {
            errorText = "Set the backend address in Settings."
            onAnswer?("Set the backend address in Settings first.")
            return
        }
        turns.append(ChatTurn(role: .user, text: question))
        isThinking = true
        errorText = nil
        Task {
            do {
                let reply = try await client.chat(turns)
                turns.append(ChatTurn(role: .assistant, text: reply.reply, searches: reply.searches, sightings: reply.sightings))
                onAnswer?(reply.reply)
            } catch {
                errorText = "Couldn’t reach your library. \(error.localizedDescription)"
                onAnswer?("Sorry, I couldn’t reach your library.")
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
