import torch
from PIL import Image
from qwen3_vl_embedding import Qwen3VLEmbedder

QWEN_EMBEDDING_MODEL_NAME = "Qwen/Qwen3-VL-Embedding-2B"
SEARCH_QUERY_INSTRUCTION = "Retrieve the photo that shows the object or place described."
MAX_IMAGE_PIXELS = 640 * 480
IMAGES_PER_MODEL_CALL = 16


class QwenMultimodalEmbedder:
    def __init__(self):
        self.reference_embedder = Qwen3VLEmbedder(
            model_name_or_path=QWEN_EMBEDDING_MODEL_NAME, max_pixels=MAX_IMAGE_PIXELS, torch_dtype=torch.bfloat16
        )
        if torch.backends.mps.is_available():
            self.reference_embedder.model.to("mps")

    def embed_images(self, images: list[Image.Image]) -> list[list[float]]:
        embeddings = []
        for start in range(0, len(images), IMAGES_PER_MODEL_CALL):
            batch = [{"image": image} for image in images[start : start + IMAGES_PER_MODEL_CALL]]
            embeddings += self.reference_embedder.process(batch).float().cpu().tolist()
        return embeddings

    def embed_search_text(self, text: str) -> list[float]:
        embeddings = self.reference_embedder.process([{"text": text, "instruction": SEARCH_QUERY_INSTRUCTION}])
        return embeddings[0].float().cpu().tolist()
