from fastapi import APIRouter, Request

search_router = APIRouter()


@search_router.get("/search")
async def search_frames(request: Request, user_id: str, query: str, limit: int = 10) -> list[dict]:
    return await request.app.state.sighting_searcher.search(user_id, query, limit)
