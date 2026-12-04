from contextlib import chdir
from pathlib import Path

import numpy as np
from ultralytics import YOLOE

YOLOE_WEIGHTS_NAME = "yoloe-26s-seg.pt"
MINIMUM_DETECTION_CONFIDENCE = 0.35


def best_detection_per_label(result) -> dict[str, dict]:
    image_height, image_width = result.orig_shape
    best_detections: dict[str, dict] = {}
    for class_index, confidence, (x1, y1, x2, y2) in zip(
        result.boxes.cls.tolist(), result.boxes.conf.tolist(), result.boxes.xyxy.tolist()
    ):
        label = result.names[int(class_index)]
        if label in best_detections and confidence <= best_detections[label]["confidence"]:
            continue
        best_detections[label] = {
            "label": label,
            "confidence": round(confidence, 2),
            "box_xywh_normalized": [
                round(x1 / image_width, 3), round(y1 / image_height, 3),
                round((x2 - x1) / image_width, 3), round((y2 - y1) / image_height, 3),
            ],
        }
    return best_detections


class YoloeObjectDetector:
    def __init__(self, model_directory: str, device: str):
        self.device = device
        Path(model_directory).mkdir(parents=True, exist_ok=True)
        with chdir(model_directory):
            self.model = YOLOE(YOLOE_WEIGHTS_NAME)
        self.model_directory = model_directory
        self.prompted_object_names: list[str] = []

    def prompt_with_object_names(self, object_names: list[str]) -> None:
        if object_names == self.prompted_object_names:
            return
        with chdir(self.model_directory):
            self.model.set_classes(object_names)
        self.prompted_object_names = object_names

    def detect_objects_in_batch(self, rgb_frames: list[np.ndarray], object_names: list[str]) -> list[dict[str, dict]]:
        if not object_names or not rgb_frames:
            return [{} for _ in rgb_frames]
        self.prompt_with_object_names(object_names)
        bgr_frames = [np.ascontiguousarray(rgb_frame[..., ::-1]) for rgb_frame in rgb_frames]
        results = self.model.predict(
            bgr_frames, device=self.device, conf=MINIMUM_DETECTION_CONFIDENCE, verbose=False
        )
        return [best_detection_per_label(result) for result in results]
