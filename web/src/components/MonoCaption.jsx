export function MonoCaption({ children, color }) {
  return (
    <span className="mono-caption" style={color ? { color } : undefined}>
      {children}
    </span>
  );
}
