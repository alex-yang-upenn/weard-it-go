import base64
import json
from datetime import datetime
from zoneinfo import ZoneInfo

from chat.sighting_chat_prompt import SIGHTING_CHAT_TOOLS, build_sighting_chat_system_prompt, describe_frame_for_model
from frame_images.stored_frame_jpeg_loader import StoredFrameJpegLoader
from integrations.openrouter_chat_client import OpenRouterChatClient
from search.sighting_searcher import SightingSearcher

MAX_MODEL_TURNS = 6
IMAGES_PER_SEARCH = 4


def read_shown_frame_ids(show_sightings_call: dict, found_frames_by_id: dict[str, dict]) -> list[str]:
    arguments = json.loads(show_sightings_call["function"]["arguments"] or "{}")
    return [frame_id for frame_id in arguments.get("frame_ids", []) if frame_id in found_frames_by_id]


class SightingChatAgent:
    def __init__(self, chat_client: OpenRouterChatClient, sighting_searcher: SightingSearcher, jpeg_loader: StoredFrameJpegLoader):
        self.chat_client = chat_client
        self.sighting_searcher = sighting_searcher
        self.jpeg_loader = jpeg_loader

    async def reply(self, user_id: str, conversation: list[dict], time_zone_name: str) -> dict:
        now = datetime.now(ZoneInfo(time_zone_name))
        messages = [{"role": "system", "content": build_sighting_chat_system_prompt(now)}, *conversation]
        found_frames_by_id: dict[str, dict] = {}
        search_queries: list[str] = []
        shown_frame_ids: list[str] = []
        for _ in range(MAX_MODEL_TURNS):
            message = await self.chat_client.complete(messages, SIGHTING_CHAT_TOOLS)
            tool_calls = message.get("tool_calls") or []
            reply_text = (message.get("content") or "").strip()
            for tool_call in tool_calls:
                if tool_call["function"]["name"] == "show_sightings":
                    shown_frame_ids = read_shown_frame_ids(tool_call, found_frames_by_id)
            searched = any(tool_call["function"]["name"] == "search_sightings" for tool_call in tool_calls)
            if not searched and (reply_text or not tool_calls):
                return {
                    "reply": reply_text,
                    "searches": search_queries,
                    "sightings": [found_frames_by_id[frame_id] for frame_id in shown_frame_ids],
                }
            messages.append({"role": "assistant", "content": message.get("content") or "", "tool_calls": tool_calls})
            image_parts: list[dict] = []
            for tool_call in tool_calls:
                arguments = json.loads(tool_call["function"]["arguments"] or "{}")
                if tool_call["function"]["name"] == "search_sightings":
                    search_queries.append(arguments["query"])
                    frames = await self.sighting_searcher.search(user_id, arguments["query"])
                    found_frames_by_id.update({frame["frame_id"]: frame for frame in frames})
                    tool_result = [describe_frame_for_model(frame, now) for frame in frames]
                    image_parts += await self.build_image_parts(frames[:IMAGES_PER_SEARCH])
                else:
                    tool_result = {"shown": shown_frame_ids}
                messages.append({"role": "tool", "tool_call_id": tool_call["id"], "content": json.dumps(tool_result)})
            if image_parts:
                messages.append({"role": "user", "content": [{"type": "text", "text": "Images of the top search results:"}, *image_parts]})
        return {"reply": "I couldn't finish looking. Try asking again.", "searches": search_queries, "sightings": []}

    async def build_image_parts(self, frames: list[dict]) -> list[dict]:
        image_parts: list[dict] = []
        for frame in frames:
            jpeg = await self.jpeg_loader.load_jpeg(frame["frame_id"])
            if jpeg is None:
                continue
            image_parts.append({"type": "text", "text": f"frame_id {frame['frame_id']}:"})
            image_parts.append({"type": "image_url", "image_url": {"url": "data:image/jpeg;base64," + base64.b64encode(jpeg).decode()}})
        return image_parts
