async function requestBackend(path, options = {}) {
  const response = await fetch(`/api${path}`, {
    ...options,
    headers: { "Content-Type": "application/json" },
    body: options.body && JSON.stringify(options.body),
  });
  if (!response.ok) throw new Error(`The backend replied ${response.status}.`);
  return response;
}

async function requestJson(path, options) {
  return (await requestBackend(path, options)).json();
}

export function frameImageUrl(imagePath) {
  return `/api${imagePath}`;
}

export function createRecordingSession(userId) {
  return requestJson("/sessions", { method: "POST", body: { user_id: userId } });
}

export async function replaceTrackedItemNames(userId, itemNames) {
  await requestBackend(`/users/${encodeURIComponent(userId)}/items`, { method: "PUT", body: { names: itemNames } });
}

export function fetchItemSightings(userId) {
  return requestJson(`/users/${encodeURIComponent(userId)}/items/sightings`);
}

export async function dismissItemSighting(userId, itemName, frameId) {
  await requestBackend(`/users/${encodeURIComponent(userId)}/items/sightings/dismissals`, {
    method: "POST",
    body: { item_name: itemName, frame_id: frameId },
  });
}

export function askAboutSightings(userId, turns) {
  return requestJson("/chat", {
    method: "POST",
    body: {
      user_id: userId,
      time_zone: Intl.DateTimeFormat().resolvedOptions().timeZone,
      messages: turns.map((turn) => ({ role: turn.role, content: turn.text })),
    },
  });
}

export async function fetchSpokenMp3(text) {
  return (await requestBackend("/speech", { method: "POST", body: { text } })).blob();
}
