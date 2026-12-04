import { X } from "lucide-react";
import { useEffect, useState } from "react";
import { frameImageUrl } from "../api/backendClient.js";

export function FrameImage({ imagePath, className = "frame-image" }) {
  return <img className={className} src={frameImageUrl(imagePath)} alt="What your camera saw" loading="lazy" />;
}

function HighlightedFrame({ imagePath, highlight, className }) {
  const [x, y, width, height] = highlight ?? [];
  return (
    <span className="highlighted-frame">
      <FrameImage imagePath={imagePath} className={className} />
      {highlight && (
        <span
          className="match-highlight"
          style={{ left: `${x * 100}%`, top: `${y * 100}%`, width: `${width * 100}%`, height: `${height * 100}%` }}
          aria-hidden="true"
        />
      )}
    </span>
  );
}

export function FrameLightbox({ imagePath, highlight, close }) {
  useEffect(() => {
    const closeOnEscape = (event) => event.key === "Escape" && close();
    window.addEventListener("keydown", closeOnEscape);
    return () => window.removeEventListener("keydown", closeOnEscape);
  }, [close]);
  return (
    <div className="lightbox" role="dialog" aria-label="Photo" onClick={close}>
      <HighlightedFrame imagePath={imagePath} highlight={highlight} className="lightbox-image" />
      <button className="lightbox-close" onClick={close} aria-label="Close photo">
        <X size={22} strokeWidth={2.6} />
      </button>
    </div>
  );
}

export function OpenableFrame({ imagePath, highlight, className = "frame-image" }) {
  const [isOpen, setIsOpen] = useState(false);
  return (
    <>
      <button className="frame-open-button" onClick={() => setIsOpen(true)} aria-label="Open photo full screen">
        <HighlightedFrame imagePath={imagePath} highlight={highlight} className={className} />
      </button>
      {isOpen && <FrameLightbox imagePath={imagePath} highlight={highlight} close={() => setIsOpen(false)} />}
    </>
  );
}
