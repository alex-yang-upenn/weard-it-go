import { createLocalVideoTrack, Room, RoomEvent } from "livekit-client";
import { useRef, useState } from "react";
import { createRecordingSession } from "../api/backendClient.js";

const CAMERA_CAPTURE = { facingMode: "environment", resolution: { width: 1280, height: 720, frameRate: 10 } };
const VIDEO_PUBLISH_OPTIONS = {
  videoEncoding: { maxBitrate: 1_500_000, maxFramerate: 10 },
  simulcast: false,
  degradationPreference: "maintain-resolution",
};

function livekitSignalUrlThroughThisPage() {
  return `${location.protocol === "https:" ? "wss" : "ws"}://${location.host}`;
}

function describeRecordingError(error) {
  if (!window.isSecureContext) return "Open this page over HTTPS to use the camera.";
  if (error?.name === "NotAllowedError") return "Camera access is blocked. Allow it in your browser settings.";
  return `Couldn’t start recording. ${error?.message ?? ""}`.trim();
}

function sendGpsAsTelemetry(room, onSent, onDenied) {
  return navigator.geolocation?.watchPosition(
    (position) => {
      const telemetry = {
        latitude: position.coords.latitude,
        longitude: position.coords.longitude,
        accuracy_m: position.coords.accuracy,
        phone_time_ms: Math.round(position.timestamp),
      };
      room.localParticipant
        .publishData(new TextEncoder().encode(JSON.stringify(telemetry)), { reliable: true, topic: "telemetry" })
        .then(onSent)
        .catch(() => {});
    },
    (error) => {
      if (error.code === error.PERMISSION_DENIED) onDenied();
    },
    { enableHighAccuracy: true },
  );
}

export function usePhoneRecorder(userId) {
  const [status, setStatus] = useState("idle");
  const [videoTrack, setVideoTrack] = useState(null);
  const [startedAtMs, setStartedAtMs] = useState(null);
  const [gpsSentCount, setGpsSentCount] = useState(0);
  const [errorText, setErrorText] = useState(null);
  const recordingRef = useRef(null);

  async function stop() {
    const recording = recordingRef.current;
    recordingRef.current = null;
    if (recording) {
      if (recording.gpsWatchId != null) navigator.geolocation.clearWatch(recording.gpsWatchId);
      recording.wakeLock?.release().catch(() => {});
      recording.track?.stop();
      await recording.room.disconnect();
    }
    setVideoTrack(null);
    setStartedAtMs(null);
    setStatus("idle");
  }

  async function start() {
    setStatus("connecting");
    setErrorText(null);
    setGpsSentCount(0);
    const recording = { room: new Room(), track: null, gpsWatchId: null, wakeLock: null };
    recordingRef.current = recording;
    recording.room.on(RoomEvent.Disconnected, () => {
      if (recordingRef.current === recording) stop();
    });
    try {
      const session = await createRecordingSession(userId);
      recording.track = await createLocalVideoTrack(CAMERA_CAPTURE);
      await recording.room.connect(livekitSignalUrlThroughThisPage(), session.token);
      await recording.room.localParticipant.publishTrack(recording.track, VIDEO_PUBLISH_OPTIONS);
      recording.gpsWatchId = sendGpsAsTelemetry(
        recording.room,
        () => setGpsSentCount((count) => count + 1),
        () => setErrorText("Location is blocked, so sightings won’t have a map position."),
      );
      recording.wakeLock = await navigator.wakeLock?.request("screen").catch(() => null);
      setVideoTrack(recording.track);
      setStartedAtMs(Date.now());
      setStatus("live");
    } catch (error) {
      await stop();
      setErrorText(describeRecordingError(error));
    }
  }

  return { status, videoTrack, startedAtMs, gpsSentCount, errorText, start, stop };
}
