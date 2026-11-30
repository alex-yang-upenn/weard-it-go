import os
from contextlib import asynccontextmanager

from fastapi import FastAPI

from api.chat_routes import chat_router
from api.frame_routes import frame_router
from api.item_sighting_routes import item_sighting_router
from api.search_routes import search_router
from api.session_routes import session_router
from api.tracked_item_routes import tracked_item_router
from chat.sighting_chat_agent import SightingChatAgent
from common.postgres_connection_pool import create_postgres_connection_pool
from common.raw_frames.raw_frame_archive import RawFrameArchive
from database.frame_search_repository import FrameSearchRepository
from database.item_sighting_repository import ItemSightingRepository
from database.session_repository import SessionRepository
from database.tracked_item_repository import TrackedItemRepository
from frame_images.stored_frame_jpeg_loader import StoredFrameJpegLoader
from integrations.embedder_client import EmbedderClient
from integrations.livekit_room_manager import LivekitRoomManager
from integrations.openrouter_chat_client import OpenRouterChatClient
from search.item_last_seen_finder import ItemLastSeenFinder
from search.sighting_searcher import SightingSearcher


@asynccontextmanager
async def open_service_connections(app: FastAPI):
    connection_pool = await create_postgres_connection_pool(os.environ["DATABASE_URL"])
    frame_search_repository = FrameSearchRepository(connection_pool)
    app.state.session_repository = SessionRepository(connection_pool)
    app.state.tracked_item_repository = TrackedItemRepository(connection_pool)
    app.state.livekit_room_manager = LivekitRoomManager(
        livekit_api_url=os.environ["LIVEKIT_API_URL"],
        livekit_public_url=os.environ["LIVEKIT_PUBLIC_URL"],
        livekit_api_key=os.environ["LIVEKIT_API_KEY"],
        livekit_api_secret=os.environ["LIVEKIT_API_SECRET"],
    )
    app.state.sighting_searcher = SightingSearcher(EmbedderClient(os.environ["EMBEDDER_URL"]), frame_search_repository)
    app.state.item_last_seen_finder = ItemLastSeenFinder(
        ItemSightingRepository(connection_pool), app.state.tracked_item_repository, app.state.sighting_searcher
    )
    app.state.stored_frame_jpeg_loader = StoredFrameJpegLoader(
        RawFrameArchive(os.environ["FRAME_ARCHIVE_DIRECTORY"]), frame_search_repository
    )
    chat_client = OpenRouterChatClient(os.environ["OPENROUTER_API_KEY"], os.environ["CHAT_MODEL"])
    app.state.sighting_chat_agent = SightingChatAgent(
        chat_client, app.state.sighting_searcher, app.state.stored_frame_jpeg_loader
    )
    yield
    await chat_client.close()
    await app.state.livekit_room_manager.close()
    await connection_pool.close()


def create_app() -> FastAPI:
    app = FastAPI(lifespan=open_service_connections)
    app.include_router(session_router)
    app.include_router(search_router)
    app.include_router(frame_router)
    app.include_router(tracked_item_router)
    app.include_router(item_sighting_router)
    app.include_router(chat_router)
    return app
