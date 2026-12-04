import { LiveVideoPreview } from "../components/LiveVideoPreview.jsx";
import { MetricTile } from "../components/MetricTile.jsx";
import { MonoCaption } from "../components/MonoCaption.jsx";
import { StatusPill } from "../components/StatusPill.jsx";
import { useNow } from "../state/useNow.js";

const HEADER_BY_STATUS = {
  live: { title: "Recording", pill: "Rec", color: "var(--red)" },
  connecting: { title: "Starting", pill: "Connecting", color: "var(--amber)" },
  idle: { title: "Ready", pill: "Camera off", color: "var(--secondary-text)" },
};

function formatDuration(milliseconds) {
  const totalSeconds = Math.max(0, Math.floor(milliseconds / 1000));
  const hours = Math.floor(totalSeconds / 3600);
  const minutes = Math.floor((totalSeconds % 3600) / 60);
  const seconds = String(totalSeconds % 60).padStart(2, "0");
  return hours > 0 ? `${hours}:${String(minutes).padStart(2, "0")}:${seconds}` : `${minutes}:${seconds}`;
}

export function RecordScreen({ recorder }) {
  const now = useNow(1000);
  const header = HEADER_BY_STATUS[recorder.status];
  const isLive = recorder.status === "live";

  return (
    <div className="stack">
      <div className="stack-tight">
        <MonoCaption>Phone camera</MonoCaption>
        <h1 className="display-xxl" style={recorder.status === "idle" ? undefined : { color: header.color }}>
          {header.title}
        </h1>
        <StatusPill text={header.pill} color={header.color} />
      </div>

      {recorder.status !== "idle" && (
        <div className="image-with-pill video-frame">
          {recorder.videoTrack ? <LiveVideoPreview track={recorder.videoTrack} /> : <span className="spinner" />}
          {isLive && (
            <span className="overlay-pill">
              <StatusPill text="Live" color="var(--red)" filled />
            </span>
          )}
        </div>
      )}

      {isLive && (
        <div className="metric-grid">
          <MetricTile label="Recording" value={formatDuration(now - recorder.startedAtMs)} />
          <MetricTile label="GPS sent" value={recorder.gpsSentCount} />
        </div>
      )}

      {recorder.errorText && <p className="error-text">{recorder.errorText}</p>}

      {recorder.status === "idle" ? (
        <button className="primary-button" onClick={recorder.start}>
          Start recording
        </button>
      ) : (
        <button className="primary-button danger" onClick={recorder.stop} disabled={!isLive}>
          {isLive ? "Stop recording" : "Starting…"}
        </button>
      )}

      <div className="card stack-tight">
        <MonoCaption>Recording</MonoCaption>
        <p>Point your phone around as you move. Keep this screen open while it records.</p>
        <p className="text-secondary small">Meta glasses connect through the iPhone app only.</p>
      </div>
    </div>
  );
}
