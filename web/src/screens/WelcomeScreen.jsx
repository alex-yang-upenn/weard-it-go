import { Glasses } from "lucide-react";
import { useState } from "react";
import { MonoCaption } from "../components/MonoCaption.jsx";

export function WelcomeScreen({ enter }) {
  const [name, setName] = useState("");
  const trimmedName = name.trim();
  return (
    <form
      className="screen stack welcome"
      onSubmit={(event) => {
        event.preventDefault();
        enter(trimmedName);
      }}
    >
      <Glasses size={44} strokeWidth={2.2} className="accent-icon" aria-hidden="true" />
      <MonoCaption>Wear’d it go</MonoCaption>
      <h1 className="display-xl">Never lose your things.</h1>
      <p className="lead text-secondary">Your camera remembers where you left things, so you don’t have to.</p>
      <label className="field">
        <MonoCaption>What should we call you?</MonoCaption>
        <input className="text-input" value={name} onChange={(event) => setName(event.target.value)} autoComplete="given-name" />
      </label>
      <button className="primary-button" type="submit" disabled={!trimmedName}>
        Get started
      </button>
    </form>
  );
}
