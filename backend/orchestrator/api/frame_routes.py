from fastapi import APIRouter, HTTPException, Request, Response

frame_router = APIRouter()


@frame_router.get("/frames/{frame_id}")
async def get_frame_as_jpeg(frame_id: str, request: Request) -> Response:
    jpeg = await request.app.state.stored_frame_jpeg_loader.load_jpeg(frame_id)
    if jpeg is None:
        raise HTTPException(status_code=404)
    return Response(content=jpeg, media_type="image/jpeg")
