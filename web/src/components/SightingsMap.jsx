import L from "leaflet";
import "leaflet/dist/leaflet.css";
import { useEffect, useRef } from "react";

const TILE_URL = "https://tile.openstreetmap.org/{z}/{x}/{y}.png";
const TILE_ATTRIBUTION =
  '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>';

function escapeHtml(text) {
  return text.replace(/[&<>"']/g, (character) => `&#${character.charCodeAt(0)};`);
}

function buildMarkerIcon(marker) {
  const html = marker.label
    ? `<span class="map-pin-label" style="--pin-color:${marker.color}">${escapeHtml(marker.label)}</span>`
    : `<span class="map-pin-dot" style="--pin-color:${marker.color};--pin-size:${marker.size}px"></span>`;
  return L.divIcon({ className: "map-pin", html, iconSize: null });
}

export function SightingsMap({ markers, className }) {
  const containerRef = useRef(null);
  const mapRef = useRef(null);
  const markerLayerRef = useRef(null);
  const hasFittedMarkersRef = useRef(false);

  useEffect(() => {
    const map = L.map(containerRef.current, { zoomControl: false, scrollWheelZoom: false });
    map.attributionControl.setPrefix(false);
    L.tileLayer(TILE_URL, { attribution: TILE_ATTRIBUTION, maxZoom: 19 }).addTo(map);
    mapRef.current = map;
    markerLayerRef.current = L.layerGroup().addTo(map);
    hasFittedMarkersRef.current = false;
    return () => map.remove();
  }, []);

  useEffect(() => {
    markerLayerRef.current.clearLayers();
    for (const marker of markers) {
      const leafletMarker = L.marker([marker.latitude, marker.longitude], {
        icon: buildMarkerIcon(marker),
        title: marker.title,
        keyboard: Boolean(marker.onSelect),
      });
      if (marker.onSelect) leafletMarker.on("click", marker.onSelect);
      leafletMarker.addTo(markerLayerRef.current);
    }
    if (!hasFittedMarkersRef.current && markers.length > 0) {
      const bounds = markers.map((marker) => [marker.latitude, marker.longitude]);
      mapRef.current.fitBounds(bounds, { padding: [48, 48], maxZoom: 17 });
      hasFittedMarkersRef.current = true;
    }
  }, [markers]);

  return <div ref={containerRef} className={className} />;
}
