import asyncio

from detection.common_object_names import COMMON_OBJECT_NAMES
from detection.yoloe_object_detector import YoloeObjectDetector
from scene_selection.object_sighting_tracker import DetectedFrame

MAX_BOXES_PER_FRAME = 12


class ObjectBoxProposer:
    def __init__(self, common_object_detector: YoloeObjectDetector):
        self.common_object_detector = common_object_detector

    async def propose_boxes(self, detected_frames: list[DetectedFrame]) -> dict[str, list[list[float]]]:
        unique_frames = list({frame.sampled_frame.frame_id: frame for frame in detected_frames}.values())
        common_detections_per_frame = await asyncio.to_thread(
            self.common_object_detector.detect_objects_in_batch, [frame.rgb for frame in unique_frames], COMMON_OBJECT_NAMES
        )
        return {
            frame.sampled_frame.frame_id: most_confident_boxes(frame, common_detections)
            for frame, common_detections in zip(unique_frames, common_detections_per_frame)
        }


def most_confident_boxes(frame: DetectedFrame, common_detections: dict[str, dict]) -> list[list[float]]:
    tracked_item_detections = [
        detection for label, detection in frame.detections.items() if label in frame.tracked_item_names
    ]
    detections = sorted(
        tracked_item_detections + list(common_detections.values()), key=lambda detection: -detection["confidence"]
    )
    return [detection["box_xywh_normalized"] for detection in detections[:MAX_BOXES_PER_FRAME]]
