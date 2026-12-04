import { MonoCaption } from "./MonoCaption.jsx";

export function MetricTile({ label, value }) {
  return (
    <div className="metric-tile">
      <MonoCaption>{label}</MonoCaption>
      <span className="metric-value">{value}</span>
    </div>
  );
}
