# Wear'd It Go?

Smart-glasses video goes in, and you can ask where you left your things. `ios/` is the phone app, `web/` is a React version of it for Android and desktop browsers (see `web/README.md`), `backend/` holds the services, and `test_iphone/` stands in for the phone.

## Backend

Each folder in `backend/` is one Docker service, wired together in `backend/docker-compose.yml`. Video flows phone → LiveKit → ingest → detector → embedder, and the orchestrator answers searches over what the embedder indexed.

**orchestrator** is the only service the phone talks to over HTTP, on port 8000. `POST /sessions` records a session in Postgres, creates a LiveKit room tagged with the user, and hands back the room URL and a join token. `GET /search` asks the embedder to embed the query text, then runs a pgvector search over that user's frames, keeping only the best match among frames whose embeddings are within 0.2 cosine distance of each other. `GET /frames/{frame_id}` reads a stored raw frame from disk and returns it as a JPEG. `PUT /users/{user_id}/items` replaces that user's tracked item descriptions (`{"names": [...]}`), and `GET /users/{user_id}/items/sightings` runs the same search the chat uses for each item name and returns the matches newest first, each with the `matched_box` of the object crop that matched (or `null` when the whole frame did). `POST /users/{user_id}/items/sightings/dismissals` (`{"item_name": ..., "frame_id": ...}`) hides a wrong match for that item, so the next best one takes over. `GET /connect` shows a QR code that opens the iPhone app and saves the backend address. Detector tags only choose which frames get indexed; they aren't shown as sightings. `POST /chat` answers questions in a conversation: it calls `deepseek/deepseek-v4.1-flash-1017` through OpenRouter (set by `CHAT_MODEL` in `docker-compose.yml`) with a `search_sightings` tool, sends the model the top result images so it can say where the item is, and returns its reply plus the frames it chose with `show_sightings`. It needs `OPENROUTER_API_KEY` in `backend/.env`; questions and frame images are sent to OpenRouter. `POST /speech` (`{"text": ...}`) returns the text spoken as an MP3 by ElevenLabs (voice and model set in `docker-compose.yml`), which the phone plays through the glasses. It needs `ELEVEN_LABS_KEY` in `backend/.env`; the spoken text is sent to ElevenLabs.

**livekit** is a stock LiveKit server configured by `livekit/livekit.yaml`. The phone joins the room the orchestrator made, publishes its camera as a video track, and sends GPS as JSON on the data topic `telemetry`. `LIVEKIT_NODE_IP` must be your machine's LAN IP so the phone can reach the media ports (7880, 7881 and UDP 50000-50100).

**ingest** is a LiveKit agent that joins every room and records until the phone leaves. It stores every frame, zstd-compressed I420, under `ingest/data/frames/<session_id>/`, with a row in the Postgres `frames` table that carries the latest GPS reading. It samples 8 frames per second onto the Redis `sampled_frames` stream, and when the phone leaves it adds a `session_ended` message to that stream.

**detector** reads `sampled_frames` in batches and runs YOLOE, prompted with the user's tracked item descriptions from the `tracked_items` table, so any description added in My Items ("blue plastic coffee cup") is looked for. A user with no items gets no detections, only snapshots. A per-session tracker turns the detections into scenes: `arrived` when an object shows up in two frames in a row, `left` when an object has not been seen for 3 seconds (pointing at the last frame it was in), and an optional `snapshot` when the view has changed enough. Each scene goes onto the Redis `scenes` stream with its JPEG, detected objects, and up to 12 object boxes to crop: the frame's tracked-item boxes plus a fresh pass of the ~300 common object names on that frame.

**embedder** reads `scenes`, writes each one to the Postgres `scenes` table, and embeds each scene's image with Qwen3-VL-Embedding-2B into the `embeddings` table. It also embeds a padded crop of each object box into `crop_embeddings`, so small things like keys aren't drowned out by the rest of the frame. Search scores each frame by its best match across the whole frame and its crops, so the whole frame is the fallback when no box covers the item. It also serves `POST /embed/text` on port 8001, which the orchestrator uses to embed search queries into the same vector space. Only frames that became scenes are searchable.

**redis** carries two streams, each read by a consumer group: `sampled_frames` (ingest → detector) and `scenes` (detector → embedder). Both are capped at about 1000 messages, and unacknowledged messages are re-read when a consumer restarts.

**postgres** runs pgvector, with the schema in `postgres/init.sql`. The tables are `sessions`, `frames` (every stored frame and where it is on disk), `scenes`, `embeddings` (one 2048-dimension vector per indexed frame), `crop_embeddings` (one per object crop), `dismissed_sightings` and `tracked_items` (each user's item descriptions). `init.sql` only runs on a fresh database; on an existing one, run the new `CREATE TABLE` by hand. Search orders a user's embeddings by cosine distance (`<=>`) to the query embedding and joins `frames` for the session, time and GPS metadata.

**common** holds the code the services share: the Postgres connection pool, the raw-frame archive and codec (zstd plus I420 to RGB and JPEG), and the Redis stream consumer and message formats for both streams.


## Usage

### Run the backend

1. Install Docker Desktop and give it at least 8 GB of memory.
2. In `backend/`, copy `.env.example` to `.env` and set `LIVEKIT_NODE_IP` to your machine's LAN IP.
3. From `backend/`, run `docker compose up -d --build`.

On a Mac, Docker can't use the GPU, so the embedder runs about 25x faster natively (Metal): set `EMBEDDER_REPLICAS=0` and `EMBEDDER_URL=http://host.docker.internal:8001` in `.env`, run `backend/embedder/run_embedder_natively_on_mac.sh` (it creates its own `.venv` on first run, which needs `uv`), then `docker compose up -d`. Leave both settings unset to run the embedder in Docker as before. The detector works the same way: set `DETECTOR_REPLICAS=0` in `.env` and run `backend/detector/run_detector_natively_on_mac.sh` to run YOLOE on the GPU (about 2.5x faster than CPU). Without a GPU the embedder takes about 6 s per image on CPU, so leave `SNAPSHOT_INTERVAL_S` unset or set it to 10 or more there, or the scene queue falls behind.

Set `SNAPSHOT_INTERVAL_S` in `.env` to also index a `snapshot` scene at most every N seconds when the view has changed. It is off by default.


### test_iphone

```
cd test_iphone
python -m venv .venv                        # then activate it: .venv\Scripts\activate (Windows) or source .venv/bin/activate
pip install -r requirements.txt
python main.py stream phone_on_laptop        # start a session, stream a sample (or any .mp4 path) with fake GPS
python main.py search "where is my phone"    # print search results as JSON (--limit, default 5)
python main.py frame <frame_id> [out.jpg]    # save a stored frame (default <frame_id>.jpg)
```

`--orchestrator-url` (default `http://localhost:8000`) and `--user-id` (default `test-iphone`) go before the command, e.g. `python main.py --user-id alice search "keys"`.

Each sample is a few [Mixkit](https://mixkit.co/) clips under the [Mixkit Stock Video Free License](https://mixkit.co/license/#videoFree), played back to back: an object, then a cut to somewhere else. Clips and trim ranges are in `samples/sample_video_catalog.py`, and each clip is downloaded into `sample_videos/` the first time it's used.

- `phone_on_laptop`: a phone on a laptop, then a living room
- `watch_at_keyboard`: hands with a watch typing, then a Venice alley
- `laptop_by_the_window`: a woman on a laptop, then a room interior
- `first_person_laptop_with_coffee`: a first-person laptop and coffee, then a house corridor

Results are checked ad hoc, for example by looking at the backend logs or querying Postgres:

```
cd backend
docker compose exec postgres psql -U weardit
```

## TODOs and extensions

iOS app:
- Build and test the new backend wiring on a real device. It hasn't been compiled since the change. The app calls `POST /sessions` with a per-install `user_id` (shown on the Stream screen) and sends GPS on the LiveKit `telemetry` data topic while streaming. Set the backend URL in Settings to `http://<LAN IP>:8000`.

Backend:
- Tune the search cutoff (`max_cosine_distance`, default 0.7) on real footage. Good matches have scored about 0.36–0.7.
- Store frames in S3 instead of `backend/ingest/data/frames`.
- Deploy to AWS with infra-as-code. Use CUDA torch wheels instead of the CPU index in the detector and embedder Dockerfiles, and give those containers an NVIDIA GPU.
- Auth: right now the phone just sends a `user_id` string.
- Phone alerts when an object arrives or leaves.
- A bigger embedding model than Qwen3-VL-Embedding-2B.

## Frontend demo

The iOS app opens a green, accessible frontend with **Find**, **My Items**,
**Glasses**, and **Settings** tabs. Choose **Explore the demo** on the welcome
screen, or use made-up details in the demo sign-in/create-account form.

- **Glasses** shows the real glasses state and starts or stops real recording (video plus GPS) to the backend. In Debug builds, "Simulated glasses" uses the phone camera instead.
- **Ask** is a chat. Each question goes to `POST /chat`; the reply shows which searches ran and the frames that back it up, with when they were seen and a Maps link when GPS was attached.
- **My Items** is a list of item descriptions, sent to the backend at launch and on every change so the detector looks for them. Each row shows how long ago the item was last seen, using the same image search as the chat (refreshed every second). The detail screen has a map of recent sightings, the last frame, its history, and a button that asks the chat about it. New items can have an optional photo, used only as the item's picture; it stays on the phone.
- **Settings** has the backend address (`http://<LAN IP>:8000`) and shows this phone's user ID. Developer tools (Debug builds) still has the detailed stream controls.
- The design is dark by default and uses Bricolage Grotesque (SIL Open Font License, bundled in `ios/weard-it-go-ios/Fonts/` as static Text and Display cuts). Settings → Appearance offers System, Light, and Dark themes; this preference
  persists across app launches. System Dynamic Type and VoiceOver are supported;
  Settings also offers larger text. No decorative animations are used.

Frontend views and sample data live in `ios/weard-it-go-ios/Frontend/`.
Sign-in is still a demo: passwords are not verified, stored, or sent, and items reset on sign-out.

Run the item store checks on a Mac with Xcode:

```sh
swiftc ios/weard-it-go-ios/Frontend/FrontendStore.swift ios/FrontendChecks/FrontendStoreChecks.swift -o /tmp/weard-frontend-checks
/tmp/weard-frontend-checks
```

Photo preparation checks (resizing, orientation, and invalid data):

```sh
swiftc ios/weard-it-go-ios/Frontend/FrontendStore.swift ios/weard-it-go-ios/Frontend/ReferencePhotoProcessor.swift ios/FrontendChecks/ReferencePhotoChecks.swift -o /tmp/weard-photo-checks
/tmp/weard-photo-checks
```
