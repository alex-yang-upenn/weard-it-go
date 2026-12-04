import { useRef, useState } from "react";
import { SightingCard } from "./SightingCard.jsx";

const VISIBLE_DEPTH = 3;
const PEEK_PIXELS = 12;
const SWIPE_DISTANCE = 70;

export function SightingStack({ sightings, now }) {
  const [frontIndex, setFrontIndex] = useState(0);
  const [dragX, setDragX] = useState(0);
  const dragRef = useRef(null);
  const justSwipedRef = useRef(false);
  const count = sightings.length;

  function step(amount) {
    setFrontIndex((index) => (index + amount + count) % count);
  }

  function startDrag(event) {
    dragRef.current = { startX: event.clientX, startY: event.clientY, horizontal: null };
  }

  function moveDrag(event) {
    const drag = dragRef.current;
    if (!drag) return;
    const deltaX = event.clientX - drag.startX;
    const deltaY = event.clientY - drag.startY;
    if (drag.horizontal === null && Math.hypot(deltaX, deltaY) > 8) drag.horizontal = Math.abs(deltaX) > Math.abs(deltaY);
    if (drag.horizontal) setDragX(deltaX);
  }

  function endDrag() {
    const drag = dragRef.current;
    dragRef.current = null;
    if (!drag?.horizontal) return;
    justSwipedRef.current = true;
    if (Math.abs(dragX) > SWIPE_DISTANCE) step(dragX < 0 ? 1 : -1);
    setDragX(0);
  }

  function ignoreClickAfterSwipe(event) {
    if (!justSwipedRef.current) return;
    justSwipedRef.current = false;
    event.preventDefault();
    event.stopPropagation();
  }

  return (
    <div className="stack-tight">
      <div
        className="sighting-stack"
        style={{ paddingTop: (Math.min(count, VISIBLE_DEPTH) - 1) * PEEK_PIXELS }}
        onPointerDown={startDrag}
        onPointerMove={moveDrag}
        onPointerUp={endDrag}
        onPointerCancel={endDrag}
        onClickCapture={ignoreClickAfterSwipe}
      >
        {sightings.map((sighting, index) => {
          const depth = (index - frontIndex + count) % count;
          if (depth >= VISIBLE_DEPTH) return null;
          const isFront = depth === 0;
          return (
            <div
              key={sighting.frame_id}
              className={isFront ? "sighting-stack-card front" : "sighting-stack-card"}
              aria-hidden={!isFront}
              style={{
                zIndex: VISIBLE_DEPTH - depth,
                "--card-dim": depth * 0.18,
                transition: isFront && dragX ? "none" : undefined,
                transform: isFront
                  ? `translateX(${dragX}px) rotate(${dragX / 22}deg)`
                  : `translateY(${-PEEK_PIXELS * depth}px) scale(${1 - 0.06 * depth})`,
              }}
            >
              <SightingCard sighting={sighting} now={now} />
            </div>
          );
        })}
      </div>
      <div className="stack-dots" role="group" aria-label={`Photo ${frontIndex + 1} of ${count}`}>
        {sightings.map((sighting, index) => (
          <button
            key={sighting.frame_id}
            className={index === frontIndex ? "stack-dot active" : "stack-dot"}
            onClick={() => setFrontIndex(index)}
            aria-label={`Show photo ${index + 1}`}
          />
        ))}
      </div>
    </div>
  );
}
