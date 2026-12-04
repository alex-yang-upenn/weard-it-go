from PIL import Image

CROP_PADDING_FRACTION = 0.12
MIN_CROP_SIDE_PIXELS = 64


def cut_padded_object_crops(image: Image.Image, boxes_xywh_normalized: list[list[float]]) -> list[tuple[list[float], Image.Image]]:
    crops = []
    for box in boxes_xywh_normalized:
        x, y, width, height = box
        left = max(0.0, x - width * CROP_PADDING_FRACTION) * image.width
        top = max(0.0, y - height * CROP_PADDING_FRACTION) * image.height
        right = min(1.0, x + width * (1 + CROP_PADDING_FRACTION)) * image.width
        bottom = min(1.0, y + height * (1 + CROP_PADDING_FRACTION)) * image.height
        if right - left < MIN_CROP_SIDE_PIXELS or bottom - top < MIN_CROP_SIDE_PIXELS:
            continue
        crops.append((box, image.crop((round(left), round(top), round(right), round(bottom)))))
    return crops
