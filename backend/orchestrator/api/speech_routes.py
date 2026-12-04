from fastapi import APIRouter, Request, Response
from pydantic import BaseModel


class SpeechRequest(BaseModel):
    text: str


speech_router = APIRouter()


@speech_router.post("/speech")
async def speak_text_as_mp3(body: SpeechRequest, request: Request) -> Response:
    mp3 = await request.app.state.elevenlabs_speech_client.synthesize_mp3(body.text)
    return Response(content=mp3, media_type="audio/mpeg")
