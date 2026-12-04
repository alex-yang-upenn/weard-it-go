import { formatSeenAt, freshnessColor, spokenAge } from "../lib/sightingFormatting.js";
import { OpenableFrame } from "./FrameImage.jsx";
import { MapsLink } from "./MapsLink.jsx";
import { MonoCaption } from "./MonoCaption.jsx";
import { StatusPill } from "./StatusPill.jsx";

export function SightingCard({ sighting, now }) {
  const telemetry = sighting.metadata?.telemetry;
  return (
    <article className="sighting-card">
      <div className="image-with-pill">
        <OpenableFrame imagePath={sighting.image_url} highlight={sighting.matched_box} />
        <span className="overlay-pill">
          <StatusPill
            text={spokenAge(sighting.received_at_ms, now)}
            color={freshnessColor(sighting.received_at_ms, now)}
            filled
          />
        </span>
      </div>
      <div className="sighting-card-body">
        <MonoCaption>{formatSeenAt(sighting.received_at_ms)}</MonoCaption>
        {telemetry && <MapsLink telemetry={telemetry} />}
      </div>
    </article>
  );
}
