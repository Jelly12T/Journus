import CoreLocation
import ImageIO
import Photos
import UniformTypeIdentifiers

nonisolated enum PhotoLibrary {

    private final class Identifier: @unchecked Sendable {
        var value = ""
    }

    static func save(_ fileURL: URL, isVideo: Bool, takenAt: Date, point: GeoPoint?) async -> String? {
        let latitude = point?.latitude
        let longitude = point?.longitude
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else { return nil }
        let options = PHAssetResourceCreationOptions()
        options.uniformTypeIdentifier = isVideo
            ? UTType(filenameExtension: fileURL.pathExtension)?.identifier
            : CGImageSourceCreateWithURL(fileURL as CFURL, nil).flatMap(CGImageSourceGetType) as String?
        let identifier = Identifier()
        do {
            try await PHPhotoLibrary.shared().performChanges {
                let request = PHAssetCreationRequest.forAsset()
                request.addResource(with: isVideo ? .video : .photo, fileURL: fileURL, options: options)
                request.creationDate = takenAt
                identifier.value = request.placeholderForCreatedAsset?.localIdentifier ?? ""
                if let latitude, let longitude {
                    request.location = CLLocation(latitude: latitude, longitude: longitude)
                }
            }
            return identifier.value
        } catch {
            return nil
        }
    }
}
