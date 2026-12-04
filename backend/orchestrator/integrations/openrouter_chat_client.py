import httpx


class OpenRouterChatClient:
    def __init__(self, api_key: str, model: str):
        self.model = model
        self.http_client = httpx.AsyncClient(
            base_url="https://openrouter.ai/api/v1",
            headers={"Authorization": f"Bearer {api_key}", "X-Title": "Weard It Go"},
            timeout=120,
        )

    async def complete(self, messages: list[dict], tools: list[dict]) -> dict:
        response = await self.http_client.post(
            "/chat/completions",
            json={"model": self.model, "messages": messages, "tools": tools, "max_tokens": 1024, "provider": {"sort": "latency"}},
        )
        response.raise_for_status()
        return response.json()["choices"][0]["message"]

    async def close(self) -> None:
        await self.http_client.aclose()
