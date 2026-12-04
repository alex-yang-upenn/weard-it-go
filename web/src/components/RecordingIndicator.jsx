import { StatusPill } from "./StatusPill.jsx";

const PILL_BY_RECORDER_STATUS = {
  live: ["Recording", "var(--red)"],
  connecting: ["Connecting", "var(--amber)"],
  idle: ["Not recording", "var(--secondary-text)"],
};

export function RecordingIndicator({ recorderStatus, openRecord }) {
  const [text, color] = PILL_BY_RECORDER_STATUS[recorderStatus];
  return (
    <button className="plain-button" onClick={openRecord} aria-label={`${text}. Open recording controls`}>
      <StatusPill text={text} color={color} />
    </button>
  );
}
