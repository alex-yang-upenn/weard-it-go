import { Map as MapIcon } from "lucide-react";

export function MapsLink({ telemetry }) {
  const mapsUrl = `https://www.google.com/maps/search/?api=1&query=${telemetry.latitude},${telemetry.longitude}`;
  return (
    <a className="text-link" href={mapsUrl} target="_blank" rel="noreferrer">
      <MapIcon size={16} strokeWidth={2.4} /> Open in Maps
    </a>
  );
}
