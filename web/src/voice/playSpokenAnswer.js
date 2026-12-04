import { fetchSpokenMp3 } from "../api/backendClient.js";

export async function playSpokenAnswer(text) {
  const audioUrl = URL.createObjectURL(await fetchSpokenMp3(text));
  const audio = new Audio(audioUrl);
  audio.onended = () => URL.revokeObjectURL(audioUrl);
  await audio.play();
}
