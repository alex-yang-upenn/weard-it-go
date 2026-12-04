import { MonoCaption } from "../components/MonoCaption.jsx";
import { RecordingIndicator } from "../components/RecordingIndicator.jsx";

const THEMES = [
  { id: "system", label: "System" },
  { id: "light", label: "Light" },
  { id: "dark", label: "Dark" },
];

export function SettingsScreen({ userName, setUserName, userId, setUserId, theme, setTheme, recorderStatus, openRecord, signOut }) {
  return (
    <div className="stack">
      <h1 className="display-l">Settings</h1>
      <RecordingIndicator recorderStatus={recorderStatus} openRecord={openRecord} />

      <section className="card stack-tight">
        <MonoCaption>Your account</MonoCaption>
        <label className="field">
          <span className="medium">Name</span>
          <input className="text-input" value={userName} onChange={(event) => setUserName(event.target.value)} />
        </label>
        <label className="field">
          <span className="medium">User ID</span>
          <input
            className="text-input mono"
            value={userId}
            onChange={(event) => setUserId(event.target.value.trim())}
            autoCapitalize="off"
            autoCorrect="off"
            spellCheck={false}
          />
          <span className="hint">Your recordings are saved under this ID. Enter your iPhone’s ID to see its sightings here.</span>
        </label>
      </section>

      <section className="card stack-tight">
        <MonoCaption>Appearance</MonoCaption>
        <div className="segmented" role="radiogroup" aria-label="Theme">
          {THEMES.map(({ id, label }) => (
            <button
              key={id}
              role="radio"
              aria-checked={id === theme}
              className={id === theme ? "segment selected" : "segment"}
              onClick={() => setTheme(id)}
            >
              {label}
            </button>
          ))}
        </div>
      </section>

      <section className="card stack-tight">
        <MonoCaption>Privacy</MonoCaption>
        <p className="small">While recording, video and location from this device are sent to your backend and indexed so you can search them.</p>
        <p className="small text-secondary">Items and reference photos are saved in this browser only.</p>
      </section>

      <button
        className="text-button danger"
        onClick={() => {
          if (window.confirm("Sign out and reset your items?")) signOut();
        }}
      >
        Sign out
      </button>
    </div>
  );
}
