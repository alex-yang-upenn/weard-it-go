import asyncio
import io
import logging
import time
from dataclasses import dataclass

from PIL import Image

from common.redis_streams.redis_stream_consumer import RedisStreamConsumer
from common.redis_streams.scene_message import SceneMessage
from indexing.padded_object_cropper import cut_padded_object_crops
from indexing.scene_repository import SceneRepository
from model.qwen_multimodal_embedder import QwenMultimodalEmbedder

MAX_SCENES_PER_BATCH = 16

logger = logging.getLogger(__name__)


@dataclass
class FrameEmbeddings:
    scene: SceneMessage
    frame_embedding: list[float]
    crop_embeddings: list[tuple[list[float], list[float]]]


class SceneBatchIndexer:
    def __init__(
        self,
        scene_consumer: RedisStreamConsumer,
        multimodal_embedder: QwenMultimodalEmbedder,
        scene_repository: SceneRepository,
    ):
        self.scene_consumer = scene_consumer
        self.multimodal_embedder = multimodal_embedder
        self.scene_repository = scene_repository

    async def index_scenes_forever(self) -> None:
        await self.scene_consumer.create_group_if_missing()
        while True:
            stream_messages = await self.scene_consumer.read_batch(MAX_SCENES_PER_BATCH)
            if not stream_messages:
                continue
            await self.index_scenes([SceneMessage.from_stream_fields(fields) for _, fields in stream_messages])
            await self.scene_consumer.acknowledge([message_id for message_id, _ in stream_messages])

    async def index_scenes(self, scenes: list[SceneMessage]) -> None:
        started_at = time.monotonic()
        for scene in scenes:
            await self.scene_repository.insert_scene(scene)
        unique_frame_scenes = list({scene.frame_id: scene for scene in scenes}.values())
        embedded_frames = await asyncio.to_thread(self.embed_frames_and_crops, unique_frame_scenes)
        for embedded_frame in embedded_frames:
            scene = embedded_frame.scene
            await self.scene_repository.insert_frame_embedding(scene.frame_id, scene.user_id, embedded_frame.frame_embedding)
            await self.scene_repository.insert_crop_embeddings(scene.frame_id, scene.user_id, embedded_frame.crop_embeddings)
        crop_count = sum(len(embedded_frame.crop_embeddings) for embedded_frame in embedded_frames)
        logger.info(
            f"embedded {len(embedded_frames)} frames and {crop_count} object crops "
            f"for {len(scenes)} scenes in {time.monotonic() - started_at:.1f}s"
        )

    def embed_frames_and_crops(self, scenes: list[SceneMessage]) -> list[FrameEmbeddings]:
        frame_images = [Image.open(io.BytesIO(scene.jpeg_bytes)).convert("RGB") for scene in scenes]
        crops_per_frame = [
            cut_padded_object_crops(image, scene.crop_boxes) for image, scene in zip(frame_images, scenes)
        ]
        crop_images = [crop for crops in crops_per_frame for _, crop in crops]
        embeddings = self.multimodal_embedder.embed_images(frame_images + crop_images)
        crop_embedding_iterator = iter(embeddings[len(frame_images) :])
        return [
            FrameEmbeddings(scene, frame_embedding, [(box, next(crop_embedding_iterator)) for box, _ in crops])
            for scene, frame_embedding, crops in zip(scenes, embeddings, crops_per_frame)
        ]
