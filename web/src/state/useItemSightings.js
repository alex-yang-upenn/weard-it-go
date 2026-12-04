import { useEffect, useState } from "react";
import { dismissItemSighting, fetchItemSightings, replaceTrackedItemNames } from "../api/backendClient.js";

const REFRESH_INTERVAL_MS = 1_000;

export function useItemSightings(userId, trackedItemNames) {
  const [sightingsByItemName, setSightingsByItemName] = useState({});
  const trackedItemNamesKey = JSON.stringify(trackedItemNames);

  useEffect(() => {
    let cancelled = false;
    async function refresh() {
      try {
        const sightings = await fetchItemSightings(userId);
        if (cancelled) return;
        const latest = Object.groupBy(sightings, (sighting) => sighting.label);
        setSightingsByItemName((current) => (JSON.stringify(current) === JSON.stringify(latest) ? current : latest));
      } catch {
        // Keep showing the last sightings until the backend is reachable again.
      }
    }
    replaceTrackedItemNames(userId, JSON.parse(trackedItemNamesKey))
      .catch(() => {})
      .finally(refresh);
    const interval = setInterval(refresh, REFRESH_INTERVAL_MS);
    return () => {
      cancelled = true;
      clearInterval(interval);
    };
  }, [userId, trackedItemNamesKey]);

  async function dismissSighting(sighting) {
    setSightingsByItemName((current) => ({
      ...current,
      [sighting.label]: (current[sighting.label] ?? []).filter((candidate) => candidate.frame_id !== sighting.frame_id),
    }));
    await dismissItemSighting(userId, sighting.label, sighting.frame_id).catch(() => {});
  }

  return { sightingsByItemName, dismissSighting };
}
