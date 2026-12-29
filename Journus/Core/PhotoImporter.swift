import AVFoundation
import PhotosUI
import UIKit

struct ImportBatch {
    var items: [ImportItem] = []
    var longVideoCount = 0
}

protocol PhotoImporting: AnyObject {
    func requestAccess() async -> Bool
    func items(from start: Date, to end: Date) -> ImportBatch
    func items(from results: [PHPickerResult]) async -> ImportBatch
    func thumbnail(of id: String) async -> UIImage?
    func latestThumbnail() async -> UIImage?
    func media(of id: String) async throws -> CapturedMedia
    func cleanUp()
}

// MARK: - PhotoImporter

final class PhotoImporter: PhotoImporting {

    private enum Source {
        case asset(PHAsset)
        case file(URL, isVideo: Bool)
    }

    private var sources: [String: Source] = [:]
    // Đủ nét cho ô ảnh cao 118 điểm
    private let thumbnailSize = 400

    // MARK: - Library

    func requestAccess() async -> Bool {
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        return status == .authorized || status == .limited
    }

    func items(from start: Date, to end: Date) -> ImportBatch {
        let options = PHFetchOptions()
        options.predicate = NSPredicate(format: "creationDate >= %@ AND creationDate < %@", start as NSDate, end as NSDate)
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]
        let result = PHAsset.fetchAssets(with: options)
        var batch = ImportBatch()
        for index in 0..<result.count {
            let asset = result.object(at: index)
            guard asset.mediaType == .image || asset.mediaType == .video,
                  !asset.mediaSubtypes.contains(.photoScreenshot),
                  let takenAt = asset.creationDate else { continue }
            let isVideo = asset.mediaType == .video
            guard !isVideo || asset.duration <= AppDefaults.maxVideoDuration else {
                batch.longVideoCount += 1
                continue
            }
            let id = asset.localIdentifier
            sources[id] = .asset(asset)
            batch.items.append(ImportItem(
                id: id,
                takenAt: takenAt,
                point: asset.location.map { GeoPoint(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude) },
                kind: isVideo ? .video : .photo
            ))
        }
        return batch
    }

    // MARK: - Picker

    func items(from results: [PHPickerResult]) async -> ImportBatch {
        var batch = ImportBatch()
        for result in results {
            let provider = result.itemProvider
            let isVideo = provider.hasItemConformingToTypeIdentifier(UTType.movie.identifier)
            guard let url = await ImportFile.copy(from: provider, type: isVideo ? .movie : .image) else { continue }
            let info = isVideo ? await ImportFile.videoInfo(at: url) : ImportFile.imageInfo(at: url)
            guard info.duration <= AppDefaults.maxVideoDuration else {
                batch.longVideoCount += 1
                try? FileManager.default.removeItem(at: url)
                continue
            }
            let id = result.assetIdentifier ?? url.lastPathComponent
            sources[id] = .file(url, isVideo: isVideo)
            batch.items.append(ImportItem(
                id: id,
                takenAt: info.takenAt ?? Date(),
                point: info.point,
                kind: isVideo ? .video : .photo
            ))
        }
        return batch
    }

    // MARK: - Thumbnails

    func thumbnail(of id: String) async -> UIImage? {
        switch sources[id] {
        case .asset(let asset):
            return await thumbnail(of: asset)
        case .file(let url, let isVideo):
            let size = thumbnailSize
            let image = await Task.detached {
                isVideo ? await ImageFile.poster(ofVideo: url) : ImageFile.downsample(url, maxPixel: size)
            }.value
            return image.map { UIImage(cgImage: $0) }
        case nil:
            return nil
        }
    }

    func latestThumbnail() async -> UIImage? {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        guard status == .authorized || status == .limited else { return nil }
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        options.fetchLimit = 1
        guard let asset = PHAsset.fetchAssets(with: .image, options: options).firstObject else { return nil }
        return await thumbnail(of: asset)
    }

    private func thumbnail(of asset: PHAsset) async -> UIImage? {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true
        let size = CGSize(width: thumbnailSize, height: thumbnailSize)
        return await withCheckedContinuation { continuation in
            PHImageManager.default().requestImage(for: asset, targetSize: size, contentMode: .aspectFill, options: options) { @Sendable image, _ in
                continuation.resume(returning: image)
            }
        }
    }

    // MARK: - Media

    func media(of id: String) async throws -> CapturedMedia {
        switch sources[id] {
        case .asset(let asset) where asset.mediaType == .video:
            guard let video = await Self.video(of: asset) else { throw CocoaError(.fileReadUnknown) }
            return .video(try await ImportFile.cleanVideo(video))
        case .asset(let asset):
            guard let data = await Self.data(of: asset) else { throw CocoaError(.fileReadUnknown) }
            return .photo(data)
        case .file(let url, true):
            return .video(try await ImportFile.cleanVideo(ImportFile.Video(asset: AVURLAsset(url: url))))
        case .file(let url, false):
            return .photo(try Data(contentsOf: url))
        case nil:
            throw CocoaError(.fileNoSuchFile)
        }
    }

    private static func data(of asset: PHAsset) async -> Data? {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true
        return await withCheckedContinuation { continuation in
            PHImageManager.default().requestImageDataAndOrientation(for: asset, options: options) { @Sendable data, _, _, _ in
                continuation.resume(returning: data)
            }
        }
    }

    private static func video(of asset: PHAsset) async -> ImportFile.Video? {
        let options = PHVideoRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true
        return await withCheckedContinuation { continuation in
            PHImageManager.default().requestAVAsset(forVideo: asset, options: options) { @Sendable video, _, _ in
                continuation.resume(returning: video.map(ImportFile.Video.init))
            }
        }
    }

    func cleanUp() {
        for case .file(let url, _) in sources.values {
            try? FileManager.default.removeItem(at: url)
        }
        sources = [:]
    }
}
