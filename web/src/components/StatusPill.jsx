export function StatusPill({ text, color, filled = false }) {
  return (
    <span className={filled ? "status-pill filled" : "status-pill"} style={{ "--pill-color": color }}>
      {!filled && <span className="status-dot" />}
      {text}
    </span>
  );
}
