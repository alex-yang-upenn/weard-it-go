import { Plus } from "lucide-react";
import { useState } from "react";
import { ItemIcon } from "../components/ItemIcon.jsx";
import { MonoCaption } from "../components/MonoCaption.jsx";
import { RecordingIndicator } from "../components/RecordingIndicator.jsx";
import { SightingsMap } from "../components/SightingsMap.jsx";
import { buildItemMapPins } from "../lib/itemMapPins.js";
import { compactAge, freshnessColor } from "../lib/sightingFormatting.js";
import { useNow } from "../state/useNow.js";
import { AddItemSheet } from "./AddItemSheet.jsx";

function ItemRow({ item, latestSighting, now, openItem }) {
  const color = latestSighting && freshnessColor(latestSighting.received_at_ms, now);
  return (
    <button className="item-row" onClick={openItem}>
      <ItemIcon item={item} size={52} />
      <span className="item-row-text">
        <span className="heading small">{item.name}</span>
        <MonoCaption color={color}>{latestSighting ? "Seen" : "Not seen yet"}</MonoCaption>
      </span>
      {latestSighting && (
        <span className="item-row-age">
          <span className="metric-value" style={{ color }}>
            {compactAge(latestSighting.received_at_ms, now)}
          </span>
          <MonoCaption>ago</MonoCaption>
        </span>
      )}
    </button>
  );
}

export function ItemsScreen({ items, sightingsByItemName, recorderStatus, openRecord, openItem, addItem }) {
  const now = useNow(30_000);
  const [isAddingItem, setIsAddingItem] = useState(false);
  const mapPins = buildItemMapPins(items, sightingsByItemName, now, openItem);

  return (
    <div className="stack">
      <RecordingIndicator recorderStatus={recorderStatus} openRecord={openRecord} />
      <div className="spread-row baseline">
        <h1 className="display-l">My Items</h1>
        <span className="display-l text-secondary">{items.length}</span>
      </div>
      <p className="text-secondary">Your camera watches for these while recording.</p>
      {mapPins.length > 0 && <SightingsMap markers={mapPins} className="map overview-map" />}
      {items.map((item) => (
        <ItemRow
          key={item.id}
          item={item}
          latestSighting={sightingsByItemName[item.name]?.[0]}
          now={now}
          openItem={() => openItem(item.id)}
        />
      ))}
      <button className="primary-button" onClick={() => setIsAddingItem(true)}>
        <Plus size={20} strokeWidth={2.6} /> Add an item
      </button>
      {isAddingItem && (
        <AddItemSheet
          save={(item) => {
            addItem(item);
            setIsAddingItem(false);
          }}
          cancel={() => setIsAddingItem(false)}
        />
      )}
    </div>
  );
}
