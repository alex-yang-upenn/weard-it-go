import { freshnessColor } from "./sightingFormatting.js";

const PIN_GROUPING_DEGREES = 0.0005;

export function buildItemMapPins(items, sightingsByItemName, now, openItem) {
  const locatedItemsByCell = new Map();
  for (const item of items) {
    const sighting = (sightingsByItemName[item.name] ?? []).find((candidate) => candidate.metadata?.telemetry);
    if (!sighting) continue;
    const { latitude, longitude } = sighting.metadata.telemetry;
    const cell = `${Math.trunc(latitude / PIN_GROUPING_DEGREES)},${Math.trunc(longitude / PIN_GROUPING_DEGREES)}`;
    locatedItemsByCell.set(cell, [...(locatedItemsByCell.get(cell) ?? []), { item, sighting, latitude, longitude }]);
  }
  return [...locatedItemsByCell.values()].map((locatedItems) => {
    const [first] = locatedItems;
    const newestMs = Math.max(...locatedItems.map((located) => located.sighting.received_at_ms));
    return {
      latitude: first.latitude,
      longitude: first.longitude,
      color: freshnessColor(newestMs, now),
      label: locatedItems.length === 1 ? first.item.name : `${locatedItems.length} items`,
      title: locatedItems.map((located) => located.item.name).join(", "),
      onSelect: locatedItems.length === 1 ? () => openItem(first.item.id) : undefined,
    };
  });
}
