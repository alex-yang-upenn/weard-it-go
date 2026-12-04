import { useState } from "react";
import { askAboutSightings } from "../api/backendClient.js";

export function useSightingChat(userId) {
  const [turns, setTurns] = useState([]);
  const [isThinking, setIsThinking] = useState(false);
  const [errorText, setErrorText] = useState(null);

  async function send(text) {
    const question = text.trim();
    if (!question || isThinking) return null;
    const conversation = [...turns, { id: crypto.randomUUID(), role: "user", text: question }];
    setTurns(conversation);
    setIsThinking(true);
    setErrorText(null);
    try {
      const reply = await askAboutSightings(userId, conversation);
      setTurns([...conversation, { id: crypto.randomUUID(), role: "assistant", text: reply.reply, sightings: reply.sightings }]);
      return reply.reply;
    } catch (error) {
      setErrorText(`Couldn’t reach your library. ${error.message}`);
      return "Sorry, I couldn’t reach your library.";
    } finally {
      setIsThinking(false);
    }
  }

  function startOver() {
    if (isThinking) return;
    setTurns([]);
    setErrorText(null);
  }

  return { turns, isThinking, errorText, send, startOver };
}
