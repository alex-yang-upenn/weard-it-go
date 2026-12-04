# Wear’d It Go — web app

A React version of the iPhone app for Android phones and desktop browsers. It has the same four tabs: **Find** (chat and voice questions), **My Items**, **Record** and **Settings**. Browsers can't pair Meta glasses, so **Record** streams the phone's own camera and GPS to the backend instead.

It runs separately from the backend and only talks to it through the Vite server's proxy: `/api/*` goes to the orchestrator and `/rtc` (LiveKit signalling) goes to LiveKit. The backend needs no changes.

## Run it

Start the backend first (`cd backend && docker compose up -d`), then:

```sh
cd web
npm install
npm run dev
```

Open `https://<your machine's LAN IP>:5173` on your phone, or `https://localhost:5173` on the same machine. The certificate is self-signed, so accept the browser warning once. HTTPS is required because browsers only allow the camera, microphone and location on secure pages.

If the backend runs on a different machine, point the proxy at it:

```sh
BACKEND_URL=http://192.168.1.20:8000 LIVEKIT_URL=http://192.168.1.20:7880 npm run dev
```

## Good to know

- Each browser gets its own user ID (`web-…`), shown in Settings. Enter your iPhone's ID there to see its sightings.
- Items, reference photos and your name are saved in the browser's local storage. Reference photos are never uploaded.
- Asking out loud uses the browser's speech recognition, which works in Chrome (including Android). In browsers without it, the mic button doesn't appear. Spoken answers come from the backend's `/speech` endpoint.
- Keep the Record screen open while recording. The page asks the screen to stay awake, but most phones stop the camera when the browser goes to the background.
- Maps use OpenStreetMap tiles.
