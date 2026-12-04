import httpx


class ElevenLabsSpeechClient:
    def __init__(self, api_key: str, voice_id: str, model_id: str):
        self.voice_id = voice_id
        self.model_id = model_id
        self.http_client = httpx.AsyncClient(
            base_url="https://api.elevenlabs.io/v1",
            headers={"xi-api-key": api_key},
            timeout=30,
        )

    async def synthesize_mp3(self, text: str) -> bytes:
        response = await self.http_client.post(
            f"/text-to-speech/{self.voice_id}",
            params={"output_format": "mp3_44100_128"},
            json={"text": text, "model_id": self.model_id},
        )
        response.raise_for_status()
        return response.content

    async def close(self) -> None:
        await self.http_client.aclose()
