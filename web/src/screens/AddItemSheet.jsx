import { ImagePlus } from "lucide-react";
import { useState } from "react";
import { ITEM_ICONS } from "../components/ItemIcon.jsx";
import { MonoCaption } from "../components/MonoCaption.jsx";
import { downsamplePhotoToJpegDataUrl } from "../lib/referencePhoto.js";
import { createTrackedItem } from "../lib/trackedItems.js";

export function AddItemSheet({ save, cancel }) {
  const [name, setName] = useState("");
  const [icon, setIcon] = useState("bag");
  const [photoDataUrl, setPhotoDataUrl] = useState(null);
  const [isPreparingPhoto, setIsPreparingPhoto] = useState(false);
  const [photoError, setPhotoError] = useState(null);
  const trimmedName = name.trim();

  async function choosePhoto(event) {
    const file = event.target.files?.[0];
    if (!file) return;
    setIsPreparingPhoto(true);
    setPhotoError(null);
    try {
      setPhotoDataUrl(await downsamplePhotoToJpegDataUrl(file));
    } catch {
      setPhotoError("That photo couldn’t be opened. Please choose another photo.");
    } finally {
      setIsPreparingPhoto(false);
    }
  }

  return (
    <div className="sheet-backdrop" onClick={cancel}>
      <form
        className="sheet stack"
        onClick={(event) => event.stopPropagation()}
        onSubmit={(event) => {
          event.preventDefault();
          save(createTrackedItem(trimmedName, icon, photoDataUrl));
        }}
      >
        <div className="sheet-header">
          <button type="button" className="text-button" onClick={cancel}>
            Cancel
          </button>
          <h2 className="heading small">Add an item</h2>
          <button type="submit" className="text-button strong" disabled={!trimmedName || isPreparingPhoto}>
            Save
          </button>
        </div>

        <label className="field">
          <MonoCaption>Describe it</MonoCaption>
          <input
            className="text-input"
            value={name}
            onChange={(event) => setName(event.target.value)}
            placeholder="e.g. Clear plastic coffee cup"
            autoFocus
          />
          <span className="hint">Your camera looks for exactly this description, so say what it looks like.</span>
        </label>

        <div className="field">
          <MonoCaption>Photo · optional</MonoCaption>
          {photoDataUrl && <img className="reference-photo" src={photoDataUrl} alt="Selected reference photo" />}
          <label className="secondary-button">
            <ImagePlus size={18} strokeWidth={2.2} /> {photoDataUrl ? "Change photo" : "Choose a photo"}
            <input type="file" accept="image/*" hidden onChange={choosePhoto} />
          </label>
          {isPreparingPhoto && <span className="hint">Preparing photo…</span>}
          {photoError && <p className="error-text">{photoError}</p>}
          <span className="hint">Only used as the item’s picture in the app. It stays in this browser.</span>
        </div>

        <div className="field">
          <MonoCaption>Icon</MonoCaption>
          <div className="chip-row">
            {Object.entries(ITEM_ICONS).map(([iconName, { Icon, label }]) => (
              <button
                key={iconName}
                type="button"
                className={iconName === icon ? "chip selected" : "chip"}
                aria-pressed={iconName === icon}
                onClick={() => setIcon(iconName)}
              >
                <Icon size={16} strokeWidth={2.2} /> {label}
              </button>
            ))}
          </div>
        </div>
      </form>
    </div>
  );
}
