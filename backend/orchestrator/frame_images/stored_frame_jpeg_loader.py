import asyncio

from common.raw_frames.raw_frame_archive import RawFrameArchive
from common.raw_frames.raw_frame_codec import convert_i420_to_rgb, decompress_raw_frame, encode_rgb_as_jpeg
from database.frame_search_repository import FrameSearchRepository


class StoredFrameJpegLoader:
    def __init__(self, frame_archive: RawFrameArchive, frame_search_repository: FrameSearchRepository):
        self.frame_archive = frame_archive
        self.frame_search_repository = frame_search_repository

    async def load_jpeg(self, frame_id: str) -> bytes | None:
        frame_file = await self.frame_search_repository.find_frame_file(frame_id)
        if frame_file is None:
            return None
        return await asyncio.to_thread(
            self.convert_stored_frame_to_jpeg, frame_file["file_path"], frame_file["width"], frame_file["height"]
        )

    def convert_stored_frame_to_jpeg(self, file_path: str, width: int, height: int) -> bytes:
        i420_bytes = decompress_raw_frame(self.frame_archive.load_frame(file_path))
        return encode_rgb_as_jpeg(convert_i420_to_rgb(i420_bytes, width, height))
