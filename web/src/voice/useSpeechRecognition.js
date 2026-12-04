import { useRef, useState } from "react";

const BrowserSpeechRecognition = window.SpeechRecognition ?? window.webkitSpeechRecognition;

function describeSpeechError(error) {
  if (error === "not-allowed" || error === "service-not-allowed") {
    return "Microphone access is blocked. Allow it in your browser settings.";
  }
  return "Couldn’t hear that. Try again.";
}

export function useSpeechRecognition(onFinalTranscript) {
  const [isListening, setIsListening] = useState(false);
  const [transcript, setTranscript] = useState("");
  const [errorText, setErrorText] = useState(null);
  const recognitionRef = useRef(null);
  const onFinalTranscriptRef = useRef(onFinalTranscript);
  onFinalTranscriptRef.current = onFinalTranscript;

  function start() {
    const recognition = new BrowserSpeechRecognition();
    recognition.lang = navigator.language;
    recognition.interimResults = true;
    let latestTranscript = "";
    recognition.onresult = (event) => {
      latestTranscript = Array.from(event.results, (result) => result[0].transcript).join("");
      setTranscript(latestTranscript);
    };
    recognition.onerror = (event) => {
      if (event.error !== "no-speech" && event.error !== "aborted") setErrorText(describeSpeechError(event.error));
    };
    recognition.onend = () => {
      recognitionRef.current = null;
      setIsListening(false);
      setTranscript("");
      if (latestTranscript.trim()) onFinalTranscriptRef.current(latestTranscript);
    };
    recognitionRef.current = recognition;
    setTranscript("");
    setErrorText(null);
    setIsListening(true);
    recognition.start();
  }

  function stop() {
    recognitionRef.current?.stop();
  }

  return { isSupported: Boolean(BrowserSpeechRecognition), isListening, transcript, errorText, start, stop };
}
