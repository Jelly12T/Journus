import AVFoundation
import CoreLocation
import ImageIO
import UniformTypeIdentifiers

nonisolated enum ImportFile {

    struct Info: Sendable {
        var takenAt: Date?
        var point: GeoPoint?
        var duration: TimeInterval = 0
    }

    struct Video: @unchecked Sendable {
        let asset: AVAsset
    }

    // MARK: - Copy

    @MainActor
    static func copy(from provider: NSItemProvider, type: UTType) async -> URL? {
        await withCheckedContinuation { continuation in
            _ = provider.loadFileRepresentation(for: type) { url, _, _ in
                guard let url else { return continuation.resume(returning: nil) }
                let copy = temporaryURL(extension: url.pathExtension)
                do {
                    try FileManager.default.copyItem(at: url, to: copy)
                    continuation.resume(returning: copy)
                } catch {
                    continuation.resume(returning: nil)
                }
            }
        }
    }

    static func temporaryURL(extension fileExtension: String) -> URL {
        FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).\(fileExtension)")
    }

    // MARK: - Image

    static func imageInfo(at url: URL) -> Info {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] else { return Info() }
        let exif = properties[kCGImagePropertyExifDictionary] as? [CFString: Any]
        let gps = properties[kCGImagePropertyGPSDictionary] as? [CFString: Any]
        return Info(takenAt: takenAt(in: exif), point: point(in: gps))
    }

    private static func takenAt(in exif: [CFString: Any]?) -> Date? {
        guard let text = exif?[kCGImagePropertyExifDateTimeOriginal] as? String else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        if let offset = exif?[kCGImagePropertyExifOffsetTimeOriginal] as? String {
            formatter.dateFormat = "yyyy:MM:dd HH:mm:ssZZZZZ"
            return formatter.date(from: text + offset)
        }
        formatter.dateFormat = "yyyy:MM:dd HH:mm:ss"
        return formatter.date(from: text)
    }

    private static func point(in gps: [CFString: Any]?) -> GeoPoint? {
        guard let latitude = gps?[kCGImagePropertyGPSLatitude] as? Double,
              let longitude = gps?[kCGImagePropertyGPSLongitude] as? Double else { return nil }
        let isSouth = gps?[kCGImagePropertyGPSLatitudeRef] as? String == "S"
        let isWest = gps?[kCGImagePropertyGPSLongitudeRef] as? String == "W"
        return GeoPoint(latitude: isSouth ? -latitude : latitude, longitude: isWest ? -longitude : longitude)
    }

    // MARK: - Video

    static func videoInfo(at url: URL) async -> Info {
        let asset = AVURLAsset(url: url)
        var info = Info()
        info.duration = (try? await asset.load(.duration).seconds) ?? 0
        let metadata = (try? await asset.load(.metadata)) ?? []
        if let item = AVMetadataItem.metadataItems(from: metadata, filteredByIdentifier: .quickTimeMetadataCreationDate).first {
            info.takenAt = try? await item.load(.dateValue)
        }
        if let item = AVMetadataItem.metadataItems(from: metadata, filteredByIdentifier: .quickTimeMetadataLocationISO6709).first,
           let text = try? await item.load(.stringValue) {
            info.point = point(inISO6709: text)
        }
        return info
    }

    static func point(inISO6709 text: String) -> GeoPoint? {
        guard let match = text.firstMatch(of: /^([+-]\d+\.?\d*)([+-]\d+\.?\d*)/),
              let latitude = Double(match.1), let longitude = Double(match.2) else { return nil }
        return GeoPoint(latitude: latitude, longitude: longitude)
    }

    static func cleanVideo(_ video: Video) async throws -> URL {
        guard let session = AVAssetExportSession(asset: video.asset, presetName: AVAssetExportPreset1920x1080) else {
            throw CocoaError(.fileWriteUnknown)
        }
        session.metadataItemFilter = .forSharing()
        let url = temporaryURL(extension: "mov")
        try await session.export(to: url, as: .mov)
        return url
    }
}
