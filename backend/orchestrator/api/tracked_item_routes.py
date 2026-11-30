from fastapi import APIRouter, Request
from pydantic import BaseModel


class ReplaceTrackedItemsRequest(BaseModel):
    names: list[str]


tracked_item_router = APIRouter()


@tracked_item_router.put("/users/{user_id}/items")
async def replace_tracked_items(user_id: str, body: ReplaceTrackedItemsRequest, request: Request) -> None:
    item_names = sorted({name.strip() for name in body.names if name.strip()})
    await request.app.state.tracked_item_repository.replace_item_names(user_id, item_names)
