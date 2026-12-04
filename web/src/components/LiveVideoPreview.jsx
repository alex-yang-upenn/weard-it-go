import { useEffect, useRef } from "react";

export function LiveVideoPreview({ track }) {
  const videoRef = useRef(null);
  useEffect(() => {
    const videoElement = videoRef.current;
    track.attach(videoElement);
    return () => {
      track.detach(videoElement);
    };
  }, [track]);
  return <video ref={videoRef} className="live-video" muted playsInline autoPlay aria-label="Live view from your camera" />;
}
