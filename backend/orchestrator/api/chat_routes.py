from typing import Literal

from fastapi import APIRouter, Request
from pydantic import BaseModel


class ChatMessage(BaseModel):
    role: Literal["user", "assistant"]
    content: str


class ChatRequest(BaseModel):
    user_id: str
    time_zone: str
    messages: list[ChatMessage]


chat_router = APIRouter()


@chat_router.post("/chat")
async def chat_about_sightings(body: ChatRequest, request: Request) -> dict:
    conversation = [message.model_dump() for message in body.messages]
    return await request.app.state.sighting_chat_agent.reply(body.user_id, conversation, body.time_zone)
