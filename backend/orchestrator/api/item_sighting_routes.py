from fastapi import APIRouter, Request

item_sighting_router = APIRouter()


@item_sighting_router.get("/users/{user_id}/items/sightings")
async def list_tracked_item_sightings(user_id: str, request: Request, limit: int = 300) -> list[dict]:
    return await request.app.state.item_last_seen_finder.find_sightings(user_id, limit)
