import Foundation
import ImageIO
import UniformTypeIdentifiers

@main
struct ReferencePhotoChecks {
    static func main() async throws {
        let context = CGContext(data: nil, width: 2400, height: 1600, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        context.setFillColor(CGColor(red: 0.2, green: 0.6, blue: 0.4, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 2400, height: 1600))
        let original = context.makeImage()!
        let data = NSMutableData()
        let destination = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(destination, original, [kCGImagePropertyOrientation: 6] as CFDictionary)
        precondition(CGImageDestinationFinalize(destination))

        let processor = ReferencePhotoProcessor()
        let photo = try await processor.prepare(data as Data)
        let preview = await processor.preview(photo.imageData)!
        let thumbnail = await processor.preview(photo.thumbnailData)!
        precondition(preview.width == 800 && preview.height == 1200, "Reference image must be resized and orientation corrected")
        precondition(thumbnail.width <= 160 && thumbnail.height <= 160, "List thumbnail must stay small")
        precondition(!photo.imageData.isEmpty && !photo.thumbnailData.isEmpty)
        do {
            _ = try await processor.prepare(Data([0, 1, 2]))
            preconditionFailure("Invalid photo data should be rejected")
        } catch ReferencePhotoProcessor.PhotoError.unreadable { }
        print("Passed reference-photo resize, orientation, thumbnail, and invalid-data checks.")
    }
}
