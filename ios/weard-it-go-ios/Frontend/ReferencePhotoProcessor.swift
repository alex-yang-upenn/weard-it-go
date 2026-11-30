import Foundation
import ImageIO
import UniformTypeIdentifiers

actor ReferencePhotoProcessor {
    static let shared = ReferencePhotoProcessor()

    func prepare(_ data: Data) throws -> ReferencePhoto {
        try Task.checkCancellation()
        guard let image = downsample(data, maximumSize: 1200),
              let thumbnail = downsample(data, maximumSize: 160),
              let imageData = jpeg(image), let thumbnailData = jpeg(thumbnail) else {
            throw PhotoError.unreadable
        }
        try Task.checkCancellation()
        return ReferencePhoto(imageData: imageData, thumbnailData: thumbnailData)
    }

    func preview(_ data: Data) -> CGImage? {
        downsample(data, maximumSize: 1200)
    }

    private func downsample(_ data: Data, maximumSize: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maximumSize,
            kCGImageSourceShouldCacheImmediately: true
        ] as CFDictionary)
    }

    private func jpeg(_ image: CGImage) -> Data? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary)
        return CGImageDestinationFinalize(destination) ? data as Data : nil
    }

    enum PhotoError: Error { case unreadable }
}

