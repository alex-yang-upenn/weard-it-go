from database.frame_search_repository import FrameSearchRepository
from frame_images.frame_image_url import frame_image_url
from integrations.embedder_client import EmbedderClient
from ranking.near_duplicate_frame_filter import drop_near_duplicate_frames

RESULTS_PER_SEARCH = 6
CANDIDATE_FRAMES_PER_RESULT = 5
MAX_COSINE_DISTANCE = 0.7


class SightingSearcher:
    def __init__(self, embedder_client: EmbedderClient, frame_search_repository: FrameSearchRepository):
        self.embedder_client = embedder_client
        self.frame_search_repository = frame_search_repository

    async def search(self, user_id: str, query: str, limit: int = RESULTS_PER_SEARCH) -> list[dict]:
        query_embedding = await self.embedder_client.embed_search_text(query)
        candidate_frames = await self.frame_search_repository.find_frames_closest_to_embedding(
            user_id, query_embedding, MAX_COSINE_DISTANCE, limit * CANDIDATE_FRAMES_PER_RESULT
        )
        matching_frames = drop_near_duplicate_frames(candidate_frames, limit)
        return [{**frame, "image_url": frame_image_url(frame["frame_id"])} for frame in matching_frames]
