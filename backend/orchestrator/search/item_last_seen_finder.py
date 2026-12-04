import asyncio

from common.tracked_item_repository import TrackedItemRepository
from database.dismissed_sighting_repository import DismissedSightingRepository
from search.sighting_searcher import RESULTS_PER_SEARCH, SightingSearcher


class ItemLastSeenFinder:
    def __init__(
        self,
        tracked_item_repository: TrackedItemRepository,
        dismissed_sighting_repository: DismissedSightingRepository,
        sighting_searcher: SightingSearcher,
    ):
        self.tracked_item_repository = tracked_item_repository
        self.dismissed_sighting_repository = dismissed_sighting_repository
        self.sighting_searcher = sighting_searcher

    async def find_sightings(self, user_id: str) -> list[dict]:
        item_names = await self.tracked_item_repository.read_item_names(user_id)
        dismissed_frame_ids_by_item_name = await self.dismissed_sighting_repository.read_dismissed_frame_ids_by_item_name(user_id)
        frames_per_item = await asyncio.gather(
            *(
                self.find_item_frames(user_id, item_name, dismissed_frame_ids_by_item_name.get(item_name, set()))
                for item_name in item_names
            )
        )
        sightings = [
            {**frame, "kind": "match", "label": item_name}
            for item_name, frames in zip(item_names, frames_per_item)
            for frame in frames
        ]
        return sorted(sightings, key=lambda sighting: sighting["received_at_ms"], reverse=True)

    async def find_item_frames(self, user_id: str, item_name: str, dismissed_frame_ids: set[str]) -> list[dict]:
        frames = await self.sighting_searcher.search(user_id, item_name, RESULTS_PER_SEARCH + len(dismissed_frame_ids))
        return [frame for frame in frames if frame["frame_id"] not in dismissed_frame_ids][:RESULTS_PER_SEARCH]
