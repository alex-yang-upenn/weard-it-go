import asyncio
import logging
import os

import numpy as np
import redis.asyncio as redis
import torch

from common.postgres_connection_pool import create_postgres_connection_pool
from common.redis_streams.redis_stream_consumer import RedisStreamConsumer
from common.redis_streams.sampled_frame_message import SAMPLED_FRAMES_STREAM
from common.tracked_item_repository import TrackedItemRepository
from detection.common_object_names import COMMON_OBJECT_NAMES
from detection.object_box_proposer import ObjectBoxProposer
from detection.sampled_frame_batch_handler import SampledFrameBatchHandler
from detection.yoloe_object_detector import YoloeObjectDetector
from scene_selection.scene_publisher import ScenePublisher
from scene_selection.scene_selector import SceneSelector

MAX_FRAMES_PER_BATCH = 16

logger = logging.getLogger(__name__)


def pick_torch_device() -> str:
    if torch.cuda.is_available():
        return "cuda"
    if torch.backends.mps.is_available():
        return "mps"
    return "cpu"


def read_snapshot_interval_seconds() -> float | None:
    snapshot_interval = os.environ.get("SNAPSHOT_INTERVAL_S")
    return float(snapshot_interval) if snapshot_interval else None


async def run_detector() -> None:
    redis_client = redis.from_url(os.environ["REDIS_URL"])
    sampled_frame_consumer = RedisStreamConsumer(redis_client, SAMPLED_FRAMES_STREAM, "detector", "detector")
    await sampled_frame_consumer.create_group_if_missing()
    device = pick_torch_device()
    tracked_item_detector = YoloeObjectDetector(os.environ["MODEL_DIRECTORY"], device)
    common_object_detector = YoloeObjectDetector(os.environ["MODEL_DIRECTORY"], device)
    common_object_detector.detect_objects_in_batch([np.zeros((320, 240, 3), dtype=np.uint8)], COMMON_OBJECT_NAMES)
    logger.info(f"YOLOE loaded on {device}, waiting for sampled frames")
    batch_handler = SampledFrameBatchHandler(
        tracked_item_detector=tracked_item_detector,
        common_object_detector=common_object_detector,
        tracked_item_repository=TrackedItemRepository(await create_postgres_connection_pool(os.environ["DATABASE_URL"])),
        object_box_proposer=ObjectBoxProposer(common_object_detector),
        scene_selector=SceneSelector(read_snapshot_interval_seconds()),
        scene_publisher=ScenePublisher(redis_client),
    )
    while True:
        stream_messages = await sampled_frame_consumer.read_batch(MAX_FRAMES_PER_BATCH)
        if not stream_messages:
            continue
        await batch_handler.handle_batch(stream_messages)
        await sampled_frame_consumer.acknowledge([message_id for message_id, _ in stream_messages])


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s: %(message)s")
    asyncio.run(run_detector())
