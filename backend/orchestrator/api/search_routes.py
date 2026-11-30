from fastapi import APIRouter, Request

search_router = APIRouter()


@search_router.get("/search")
async def search_frames(
    request: Request, user_id: str, query: str, limit: int = 10, max_cosine_distance: float = 0.7
) -> list[dict]:
    return await request.app.state.sighting_searcher.search(user_id, query, limit, max_cosine_distance)
