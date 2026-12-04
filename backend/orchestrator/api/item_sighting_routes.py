from fastapi import APIRouter, Request
from pydantic import BaseModel


class DismissSightingRequest(BaseModel):
    item_name: str
    frame_id: str


item_sighting_router = APIRouter()


@item_sighting_router.get("/users/{user_id}/items/sightings")
async def list_tracked_item_sightings(user_id: str, request: Request) -> list[dict]:
    return await request.app.state.item_last_seen_finder.find_sightings(user_id)


@item_sighting_router.post("/users/{user_id}/items/sightings/dismissals")
async def dismiss_tracked_item_sighting(user_id: str, body: DismissSightingRequest, request: Request) -> None:
    await request.app.state.dismissed_sighting_repository.dismiss(user_id, body.item_name, body.frame_id)
