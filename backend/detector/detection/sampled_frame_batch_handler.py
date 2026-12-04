import asyncio

from common.raw_frames.raw_frame_codec import convert_i420_to_rgb, decompress_raw_frame
from common.redis_streams.sampled_frame_message import SampledFrameMessage, is_session_ended_message
from common.tracked_item_repository import TrackedItemRepository
from detection.common_object_names import COMMON_OBJECT_NAMES
from detection.object_box_proposer import ObjectBoxProposer
from detection.yoloe_object_detector import YoloeObjectDetector
from scene_selection.object_sighting_tracker import DetectedFrame
from scene_selection.scene_publisher import ScenePublisher
from scene_selection.scene_selector import SceneSelector

FRAMES_PER_COMMON_OBJECT_DETECTION = 4


def decode_sampled_frame_to_rgb(sampled_frame: SampledFrameMessage):
    i420_bytes = decompress_raw_frame(sampled_frame.compressed_i420_bytes)
    return convert_i420_to_rgb(i420_bytes, sampled_frame.width, sampled_frame.height)


class SampledFrameBatchHandler:
    def __init__(
        self,
        tracked_item_detector: YoloeObjectDetector,
        common_object_detector: YoloeObjectDetector,
        tracked_item_repository: TrackedItemRepository,
        object_box_proposer: ObjectBoxProposer,
        scene_selector: SceneSelector,
        scene_publisher: ScenePublisher,
    ):
        self.tracked_item_detector = tracked_item_detector
        self.common_object_detector = common_object_detector
        self.tracked_item_repository = tracked_item_repository
        self.object_box_proposer = object_box_proposer
        self.scene_selector = scene_selector
        self.scene_publisher = scene_publisher

    async def handle_batch(self, stream_messages: list[tuple[bytes, dict]]) -> None:
        sampled_frames = [
            SampledFrameMessage.from_stream_fields(fields)
            for _, fields in stream_messages
            if not is_session_ended_message(fields)
        ]
        rgb_frames = [decode_sampled_frame_to_rgb(sampled_frame) for sampled_frame in sampled_frames]
        detections_per_frame, tracked_item_names_per_frame = await self.detect_each_users_objects(sampled_frames, rgb_frames)
        detected_frames = iter(
            DetectedFrame(sampled_frame, rgb, detections, tracked_item_names)
            for sampled_frame, rgb, detections, tracked_item_names
            in zip(sampled_frames, rgb_frames, detections_per_frame, tracked_item_names_per_frame)
        )
        selected_scenes = []
        for _, fields in stream_messages:
            if is_session_ended_message(fields):
                selected_scenes += self.scene_selector.end_session(fields[b"session_id"].decode())
            else:
                selected_scenes += self.scene_selector.select_scenes(next(detected_frames))
        crop_boxes_by_frame_id = await self.object_box_proposer.propose_boxes(
            [selected_scene.detected_frame for selected_scene in selected_scenes]
        )
        for selected_scene in selected_scenes:
            frame_id = selected_scene.detected_frame.sampled_frame.frame_id
            await self.scene_publisher.publish_scene(selected_scene, crop_boxes_by_frame_id[frame_id])

    async def detect_each_users_objects(
        self, sampled_frames: list[SampledFrameMessage], rgb_frames: list
    ) -> tuple[list[dict], list[frozenset[str]]]:
        detections_per_frame = await self.detect_common_objects_every_few_frames(sampled_frames, rgb_frames)
        tracked_item_names_per_frame: list[frozenset[str]] = [frozenset() for _ in sampled_frames]
        for user_id in {sampled_frame.user_id for sampled_frame in sampled_frames}:
            frame_indices = [index for index, sampled_frame in enumerate(sampled_frames) if sampled_frame.user_id == user_id]
            item_names = await self.tracked_item_repository.read_item_names(user_id)
            item_detections = await asyncio.to_thread(
                self.tracked_item_detector.detect_objects_in_batch, [rgb_frames[index] for index in frame_indices], item_names
            )
            for index, detections in zip(frame_indices, item_detections):
                detections_per_frame[index] = {**detections_per_frame[index], **detections}
                tracked_item_names_per_frame[index] = frozenset(item_names)
        return detections_per_frame, tracked_item_names_per_frame

    async def detect_common_objects_every_few_frames(self, sampled_frames: list[SampledFrameMessage], rgb_frames: list) -> list[dict]:
        detected_indices: list[int] = []
        for session_id in dict.fromkeys(sampled_frame.session_id for sampled_frame in sampled_frames):
            session_indices = [index for index, sampled_frame in enumerate(sampled_frames) if sampled_frame.session_id == session_id]
            detected_indices += session_indices[::FRAMES_PER_COMMON_OBJECT_DETECTION]
        common_detections = await asyncio.to_thread(
            self.common_object_detector.detect_objects_in_batch, [rgb_frames[index] for index in detected_indices], COMMON_OBJECT_NAMES
        )
        common_detections_by_index = dict(zip(detected_indices, common_detections))
        latest_by_session: dict[str, dict] = {}
        detections_per_frame: list[dict] = []
        for index, sampled_frame in enumerate(sampled_frames):
            if index in common_detections_by_index:
                latest_by_session[sampled_frame.session_id] = common_detections_by_index[index]
            detections_per_frame.append(dict(latest_by_session[sampled_frame.session_id]))
        return detections_per_frame
