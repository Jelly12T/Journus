import AVFoundation
import ImageIO
import UniformTypeIdentifiers

nonisolated enum ImageFile {

    static func downsample(_ url: URL, maxPixel: Int) -> CGImage? {
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel
        ] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options)
    }

    static func writeLight(from source: URL, to destination: URL) throws {
        guard let image = downsample(source, maxPixel: AppDefaults.lightPhotoSize) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        try write(image, to: destination)
    }

    static func writePoster(ofVideo source: URL, to destination: URL) async throws {
        guard let image = await poster(ofVideo: source) else { throw CocoaError(.fileReadCorruptFile) }
        try write(image, to: destination)
    }

    static func poster(ofVideo source: URL) async -> CGImage? {
        let generator = AVAssetImageGenerator(asset: AVURLAsset(url: source))
        generator.appliesPreferredTrackTransform = true
        return try? await generator.image(at: .zero).image
    }

    private static func write(_ image: CGImage, to destination: URL) throws {
        let data = NSMutableData()
        // Nén JPEG 85%
        let options = [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary
        guard let target = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        CGImageDestinationAddImage(target, image, options)
        guard CGImageDestinationFinalize(target) else { throw CocoaError(.fileWriteUnknown) }
        try (data as Data).write(to: destination, options: .atomic)
    }
}
