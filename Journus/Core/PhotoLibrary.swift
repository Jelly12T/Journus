import CoreLocation
import ImageIO
import Photos
import UniformTypeIdentifiers

nonisolated enum PhotoLibrary {
    static func save(_ fileURL: URL, isVideo: Bool, takenAt: Date, point: GeoPoint?) async -> Bool {
        let latitude = point?.latitude
        let longitude = point?.longitude
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else { return false }
        let options = PHAssetResourceCreationOptions()
        options.uniformTypeIdentifier = isVideo ? UTType.quickTimeMovie.identifier : CGImageSourceCreateWithURL(fileURL as CFURL, nil)
            .flatMap(CGImageSourceGetType) as String?
        do {
            try await PHPhotoLibrary.shared().performChanges {
                let request = PHAssetCreationRequest.forAsset()
                request.addResource(with: isVideo ? .video : .photo, fileURL: fileURL, options: options)
                request.creationDate = takenAt
                if let latitude, let longitude {
                    request.location = CLLocation(latitude: latitude, longitude: longitude)
                }
            }
            return true
        } catch {
            return false
        }
    }
}
