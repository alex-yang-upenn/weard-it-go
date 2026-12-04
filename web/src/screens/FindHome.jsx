import { Video } from "lucide-react";
import { FrameImage } from "../components/FrameImage.jsx";
import { iconForItem } from "../components/ItemIcon.jsx";
import { RecordingIndicator } from "../components/RecordingIndicator.jsx";
import { freshnessColor, spokenAge } from "../lib/sightingFormatting.js";
import { questionAbout } from "../lib/trackedItems.js";

function greeting(userName) {
  const hour = new Date().getHours();
  const partOfDay = hour < 12 ? "Good morning" : hour < 18 ? "Good afternoon" : "Good evening";
  return `${partOfDay}, ${userName}`;
}

function RecentlySeenTile({ item, sighting, now, ask }) {
  const age = spokenAge(sighting.received_at_ms, now);
  return (
    <button className="recent-tile" onClick={ask} aria-label={`${item.name}, seen ${age}`}>
      <FrameImage imagePath={sighting.image_url} className="recent-tile-image" />
      <span className="recent-tile-text">
        <span className="recent-tile-name">{item.name}</span>
        <span className="recent-tile-age" style={{ color: freshnessColor(sighting.received_at_ms, now) }}>
          {age}
        </span>
      </span>
    </button>
  );
}

export function FindHome({ userName, items, sightingsByItemName, now, recorderStatus, openRecord, ask }) {
  const recentlySeen = items
    .map((item) => ({ item, sighting: sightingsByItemName[item.name]?.[0] }))
    .filter((entry) => entry.sighting)
    .sort((first, second) => second.sighting.received_at_ms - first.sighting.received_at_ms);

  return (
    <div className="stack-loose">
      <header className="stack-tight">
        <div className="spread-row">
          <span className="text-secondary medium">{greeting(userName)}</span>
          <RecordingIndicator recorderStatus={recorderStatus} openRecord={openRecord} />
        </div>
        <h1 className="display-xl">Where’d it go?</h1>
      </header>

      <section className="stack-tight">
        <h2 className="heading">Recently seen</h2>
        {recentlySeen.length > 0 ? (
          <div className="recent-tiles">
            {recentlySeen.map(({ item, sighting }) => (
              <RecentlySeenTile key={item.id} item={item} sighting={sighting} now={now} ask={() => ask(questionAbout(item.name))} />
            ))}
          </div>
        ) : (
          <div className="card stack-tight">
            <Video size={30} strokeWidth={2.2} className="accent-icon" aria-hidden="true" />
            <h3 className="heading small">Nothing seen yet</h3>
            <p className="text-secondary small">Start recording and look around. Your things show up here as soon as they’re spotted.</p>
            <button className="primary-button" onClick={openRecord}>
              Start recording
            </button>
          </div>
        )}
      </section>

      <section className="stack-tight">
        <h2 className="heading">Your things</h2>
        <div className="chip-row">
          {items.map((item) => {
            const Icon = iconForItem(item);
            return (
              <button key={item.id} className="chip" onClick={() => ask(questionAbout(item.name))}>
                <Icon size={16} strokeWidth={2.2} /> {item.name}
              </button>
            );
          })}
        </div>
      </section>
    </div>
  );
}
