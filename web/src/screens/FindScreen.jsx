import { ArrowUp, Mic, Square, SquarePen } from "lucide-react";
import { useEffect, useRef, useState } from "react";
import { SightingCard } from "../components/SightingCard.jsx";
import { SightingStack } from "../components/SightingStack.jsx";
import { useNow } from "../state/useNow.js";
import { playSpokenAnswer } from "../voice/playSpokenAnswer.js";
import { useSpeechRecognition } from "../voice/useSpeechRecognition.js";
import { FindHome } from "./FindHome.jsx";

function ChatTurn({ turn, now, turnRef }) {
  if (turn.role === "user") {
    return (
      <p className="chat-bubble" ref={turnRef}>
        {turn.text}
      </p>
    );
  }
  return (
    <div className="stack-tight chat-answer" ref={turnRef}>
      <p className="assistant-reply">{turn.text}</p>
      {turn.sightings.length > 1 ? (
        <SightingStack sightings={turn.sightings} now={now} />
      ) : (
        turn.sightings.map((sighting) => <SightingCard key={sighting.frame_id} sighting={sighting} now={now} />)
      )}
    </div>
  );
}

export function FindScreen({ userName, items, sightingsByItemName, chat, recorderStatus, openRecord }) {
  const now = useNow(30_000);
  const [draft, setDraft] = useState("");
  const bottomRef = useRef(null);
  const newestTurnRef = useRef(null);
  const speech = useSpeechRecognition(async (spokenQuestion) => {
    const answer = await chat.send(spokenQuestion);
    if (answer) playSpokenAnswer(answer).catch(() => {});
  });

  const newestTurn = chat.turns.at(-1);

  useEffect(() => {
    if (newestTurn?.role === "assistant") {
      newestTurnRef.current?.scrollIntoView({ behavior: "smooth", block: "start" });
    } else if (newestTurn) {
      bottomRef.current?.scrollIntoView({ behavior: "smooth", block: "end" });
    }
  }, [newestTurn]);

  useEffect(() => {
    if (chat.isThinking || speech.isListening) bottomRef.current?.scrollIntoView({ behavior: "smooth", block: "end" });
  }, [chat.isThinking, speech.isListening, speech.transcript]);

  function send(text) {
    chat.send(text);
    setDraft("");
  }

  const errorText = chat.errorText ?? speech.errorText;
  const showMicrophone = speech.isSupported && !draft.trim();

  return (
    <div className="find-screen">
      {chat.turns.length > 0 ? (
        <div className="screen-toolbar">
          <button className="text-button" onClick={chat.startOver} disabled={chat.isThinking}>
            <SquarePen size={18} strokeWidth={2.2} /> New chat
          </button>
        </div>
      ) : (
        <FindHome
          userName={userName}
          items={items}
          sightingsByItemName={sightingsByItemName}
          now={now}
          recorderStatus={recorderStatus}
          openRecord={openRecord}
          ask={send}
        />
      )}

      <div className="chat-turns">
        {chat.turns.map((turn) => (
          <ChatTurn key={turn.id} turn={turn} now={now} turnRef={turn === newestTurn ? newestTurnRef : undefined} />
        ))}
        {speech.isListening && <p className="chat-bubble listening">{speech.transcript || "Listening…"}</p>}
        {chat.isThinking && (
          <div className="thinking-row">
            <span className="spinner" /> Searching
          </div>
        )}
        {errorText && <p className="error-text">{errorText}</p>}
      </div>
      <div ref={bottomRef} />

      <form
        className="input-bar"
        onSubmit={(event) => {
          event.preventDefault();
          send(draft);
        }}
      >
        <div className="input-bar-inner">
          <input
            className="chat-input"
            value={draft}
            onChange={(event) => setDraft(event.target.value)}
            placeholder={speech.isListening ? "Listening…" : "Where are my keys?"}
            enterKeyHint="send"
            aria-label="Ask where something is"
          />
          {showMicrophone ? (
            <button
              type="button"
              className={speech.isListening ? "round-button listening" : "round-button"}
              onClick={speech.isListening ? speech.stop : speech.start}
              disabled={chat.isThinking && !speech.isListening}
              aria-label={speech.isListening ? "Stop listening" : "Ask out loud"}
            >
              {speech.isListening ? <Square size={18} fill="currentColor" /> : <Mic size={20} strokeWidth={2.4} />}
            </button>
          ) : (
            <button type="submit" className="round-button" disabled={chat.isThinking || !draft.trim()} aria-label="Send">
              <ArrowUp size={20} strokeWidth={2.6} />
            </button>
          )}
        </div>
      </form>
    </div>
  );
}
