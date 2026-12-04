const MINUTE_MS = 60_000;
const HOUR_MS = 60 * MINUTE_MS;
const DAY_MS = 24 * HOUR_MS;

const relativeTimeFormat = new Intl.RelativeTimeFormat(undefined, { numeric: "auto", style: "short" });

export function freshnessColor(receivedAtMs, now) {
  if (receivedAtMs == null) return "var(--secondary-text)";
  const age = now - receivedAtMs;
  if (age < HOUR_MS) return "var(--accent)";
  if (age < DAY_MS) return "var(--amber)";
  return "var(--secondary-text)";
}

export function compactAge(receivedAtMs, now) {
  const minutes = Math.max(0, Math.floor((now - receivedAtMs) / MINUTE_MS));
  if (minutes < 1) return "now";
  if (minutes < 60) return `${minutes}m`;
  if (minutes < 48 * 60) return `${Math.floor(minutes / 60)}h`;
  return `${Math.floor(minutes / 1440)}d`;
}

export function spokenAge(receivedAtMs, now) {
  const age = now - receivedAtMs;
  if (age < MINUTE_MS) return "Just now";
  const [value, unit] =
    age < HOUR_MS ? [age / MINUTE_MS, "minute"] : age < DAY_MS ? [age / HOUR_MS, "hour"] : [age / DAY_MS, "day"];
  const text = relativeTimeFormat.format(-Math.round(value), unit);
  return text[0].toUpperCase() + text.slice(1);
}

export function formatSeenAt(receivedAtMs) {
  return new Date(receivedAtMs).toLocaleString(undefined, {
    weekday: "short",
    day: "numeric",
    month: "short",
    hour: "numeric",
    minute: "2-digit",
  });
}

export function sightingKey(sighting) {
  return `${sighting.frame_id}-${sighting.label}`;
}
