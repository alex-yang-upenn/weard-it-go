from database.item_sighting_repository import ItemSightingRepository
from database.tracked_item_repository import TrackedItemRepository
from search.sighting_searcher import SightingSearcher

POSSIBLE_MATCH_MAX_COSINE_DISTANCE = 0.7


class ItemLastSeenFinder:
    def __init__(
        self,
        item_sighting_repository: ItemSightingRepository,
        tracked_item_repository: TrackedItemRepository,
        sighting_searcher: SightingSearcher,
    ):
        self.item_sighting_repository = item_sighting_repository
        self.tracked_item_repository = tracked_item_repository
        self.sighting_searcher = sighting_searcher

    async def find_sightings(self, user_id: str, result_limit: int) -> list[dict]:
        sightings = await self.item_sighting_repository.find_recent_tracked_item_sightings(user_id, result_limit)
        detected_item_names = {sighting["label"] for sighting in sightings}
        for item_name in await self.tracked_item_repository.read_item_names(user_id):
            if item_name in detected_item_names:
                continue
            for frame in await self.sighting_searcher.search(user_id, item_name, 1, POSSIBLE_MATCH_MAX_COSINE_DISTANCE):
                sightings.append({
                    "frame_id": frame["frame_id"],
                    "kind": "possible_match",
                    "label": item_name,
                    "received_at_ms": frame["received_at_ms"],
                    "metadata": frame["metadata"],
                    "image_url": frame["image_url"],
                })
        return sightings
