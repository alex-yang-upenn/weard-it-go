import { ChevronLeft, Map as MapIcon, Search } from "lucide-react";
import { useState } from "react";
import { FrameImage, FrameLightbox, OpenableFrame } from "../components/FrameImage.jsx";
import { ItemIcon } from "../components/ItemIcon.jsx";
import { MapsLink } from "../components/MapsLink.jsx";
import { MonoCaption } from "../components/MonoCaption.jsx";
import { SightingsMap } from "../components/SightingsMap.jsx";
import { formatSeenAt, freshnessColor, sightingKey, spokenAge } from "../lib/sightingFormatting.js";
import { useNow } from "../state/useNow.js";

const MAPPED_SIGHTING_COUNT = 10;
const HISTORY_SIGHTING_COUNT = 20;

function LastSeenPanel({ sighting, now, notIt }) {
  if (!sighting) {
    return (
      <div className="stack-tight">
        <MonoCaption>Last seen</MonoCaption>
        <p className="display-l text-secondary">Not seen yet</p>
        <p className="text-secondary">Start recording on the Record tab and look around. It shows up here once it’s spotted.</p>
      </div>
    );
  }
  const color = freshnessColor(sighting.received_at_ms, now);
  return (
    <div className="stack-tight">
      <MonoCaption>Last seen</MonoCaption>
      <p className="display-xl" style={{ color }}>
        {spokenAge(sighting.received_at_ms, now)}
      </p>
      <MonoCaption>{formatSeenAt(sighting.received_at_ms)}</MonoCaption>
      <OpenableFrame imagePath={sighting.image_url} highlight={sighting.matched_box} className="frame-image rounded" />
      <div className="spread-row">
        {sighting.metadata?.telemetry ? <MapsLink telemetry={sighting.metadata.telemetry} /> : <span />}
        <button className="text-button muted" onClick={() => notIt(sighting)}>
          Not it
        </button>
      </div>
    </div>
  );
}

function SightingHistoryRow({ sighting, now }) {
  const [isOpen, setIsOpen] = useState(false);
  return (
    <>
      <button className="history-row" onClick={() => setIsOpen(true)}>
        <FrameImage imagePath={sighting.image_url} className="history-thumbnail" />
        <span className="item-row-text">
          <span className="semibold">{spokenAge(sighting.received_at_ms, now)}</span>
          <MonoCaption>{formatSeenAt(sighting.received_at_ms)}</MonoCaption>
        </span>
      </button>
      {isOpen && (
        <FrameLightbox imagePath={sighting.image_url} highlight={sighting.matched_box} close={() => setIsOpen(false)} />
      )}
    </>
  );
}

export function ItemDetailScreen({ item, sightings, goBack, findNow, notIt, remove }) {
  const now = useNow(30_000);
  const mapMarkers = sightings
    .filter((sighting) => sighting.metadata?.telemetry)
    .slice(0, MAPPED_SIGHTING_COUNT)
    .map((sighting, index) => ({
      latitude: sighting.metadata.telemetry.latitude,
      longitude: sighting.metadata.telemetry.longitude,
      color: index === 0 ? freshnessColor(sighting.received_at_ms, now) : "var(--secondary-text)",
      size: index === 0 ? 18 : 10,
      title: index === 0 ? item.name : formatSeenAt(sighting.received_at_ms),
    }));

  return (
    <div className="stack">
      <div className="detail-header">
        {mapMarkers.length > 0 ? (
          <SightingsMap markers={mapMarkers} className="map detail-map" />
        ) : (
          <div className="detail-map empty-map">
            <MapIcon size={44} strokeWidth={1.8} aria-hidden="true" />
          </div>
        )}
        <button className="back-button" onClick={goBack} aria-label="Back to My Items">
          <ChevronLeft size={24} strokeWidth={2.6} />
        </button>
      </div>

      <div className="inline-row">
        <ItemIcon item={item} size={56} />
        <h1 className="display-m">{item.name}</h1>
      </div>
      <LastSeenPanel sighting={sightings[0]} now={now} notIt={notIt} />
      <button className="primary-button" onClick={findNow}>
        <Search size={18} strokeWidth={2.6} /> Find it now
      </button>

      {sightings.length > 1 && (
        <section className="stack-tight">
          <h2 className="heading">History</h2>
          {sightings.slice(1, HISTORY_SIGHTING_COUNT + 1).map((sighting) => (
            <SightingHistoryRow key={sightingKey(sighting)} sighting={sighting} now={now} />
          ))}
        </section>
      )}

      {item.photoDataUrl && (
        <section className="stack-tight">
          <h2 className="heading">Reference photo</h2>
          <img className="reference-photo" src={item.photoDataUrl} alt={`Reference photo of ${item.name}`} />
        </section>
      )}

      <button
        className="text-button danger"
        onClick={() => {
          if (window.confirm(`Remove ${item.name} from My Items?`)) remove();
        }}
      >
        Remove from My Items
      </button>
    </div>
  );
}
