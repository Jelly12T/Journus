import Combine
import UIKit

struct TripPhoto {
    let image: UIImage
    let takenOn: CalendarDay?
}

enum CapturedMedia {
    case photo(Data)
    case video(URL)

    var kind: Photo.Kind {
        switch self {
        case .photo: .photo
        case .video: .video
        }
    }
}

protocol PhotoServicing: AnyObject {
    var all: [Photo] { get }
    var publisher: AnyPublisher<[Photo], Never> { get }
    func add(_ photo: Photo, media: CapturedMedia) throws
    func save(_ photo: Photo) throws
    func remove(where shouldRemove: (Photo) -> Bool)
    func loadImage(for photo: Photo) async -> UIImage?
    func videoURL(of photo: Photo) -> URL?
    func cover(of trip: Trip) -> TripPhoto?
    func exportOriginals() async
    func finishImport(of photo: Photo) async
    func shareURL(of photo: Photo) async -> URL?
}

// MARK: - PhotoService

final class PhotoService: PhotoServicing {

    private let folder: URL
    private let store: JSONFileStore<Photo>
    private let session: SessionStoring
    private let cache = NSCache<NSUUID, UIImage>()
    private var lightTasks: [UUID: Task<Void, Never>] = [:]
    private var isExporting = false
    // Đủ nét cho khung ảnh lớn nhất trong app, đơn vị pixel
    private let displaySize = 1400

    var all: [Photo] { store.items }
    var publisher: AnyPublisher<[Photo], Never> { store.publisher }

    init(session: SessionStoring, folder: URL = URL.applicationSupportDirectory.appending(path: "photos")) {
        self.session = session
        self.folder = folder
        store = JSONFileStore(fileURL: folder.appending(path: "photos.json"))
    }

    // MARK: - Write

    func add(_ photo: Photo, media: CapturedMedia) throws {
        let originalURL = originalURL(of: photo)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        switch media {
        case .photo(let data): try data.write(to: originalURL, options: .atomic)
        case .video(let url): try FileManager.default.moveItem(at: url, to: originalURL)
        }
        do {
            try store.save(photo)
        } catch {
            try? FileManager.default.removeItem(at: originalURL)
            throw error
        }
        makeLight(of: photo)
    }

    func save(_ photo: Photo) throws {
        try store.save(photo)
    }

    func remove(where shouldRemove: (Photo) -> Bool) {
        let removed = all.filter(shouldRemove)
        let ids = Set(removed.map(\.id))
        guard !ids.isEmpty, (try? store.remove { ids.contains($0.id) }) != nil else { return }
        for photo in removed {
            cache.removeObject(forKey: photo.id as NSUUID)
            let urls = [originalURL(of: photo), lightURL(of: photo)]
            let lightTask = lightTasks.removeValue(forKey: photo.id)
            Task {
                await lightTask?.value
                urls.forEach { try? FileManager.default.removeItem(at: $0) }
            }
        }
    }

    @discardableResult
    private func makeLight(of photo: Photo) -> Task<Void, Never> {
        if let running = lightTasks[photo.id] { return running }
        let originalURL = originalURL(of: photo)
        let lightURL = lightURL(of: photo)
        let isVideo = photo.kind == .video
        let task: Task<Void, Never> = Task.detached(priority: .userInitiated) {
            if isVideo {
                try? await ImageFile.writePoster(ofVideo: originalURL, to: lightURL)
            } else {
                try? ImageFile.writeLight(from: originalURL, to: lightURL)
            }
        }
        lightTasks[photo.id] = task
        return task
    }

    // MARK: - Images

    func loadImage(for photo: Photo) async -> UIImage? {
        if let cached = cache.object(forKey: photo.id as NSUUID) { return cached }
        let lightURL = lightURL(of: photo)
        if !exists(lightURL) {
            await makeLight(of: photo).value
            lightTasks[photo.id] = nil
        }
        let size = displaySize
        let image = await Task.detached(priority: .userInitiated) { ImageFile.downsample(lightURL, maxPixel: size) }.value
        guard let image else { return nil }
        let result = UIImage(cgImage: image)
        cache.setObject(result, forKey: photo.id as NSUUID)
        return result
    }

    func videoURL(of photo: Photo) -> URL? {
        photo.kind == .video ? originalURL(of: photo) : nil
    }

    func cover(of trip: Trip) -> TripPhoto? {
        if let id = trip.coverPhotoID, let sample = UIImage(named: id) {
            return TripPhoto(image: sample, takenOn: trip.dates?.start)
        }
        let first = all
            .filter { $0.tripID == trip.id && !$0.isDraft && $0.visibility == .group }
            .min { $0.takenAt < $1.takenAt }
        guard let first else { return nil }
        let key = first.id as NSUUID
        guard let image = cache.object(forKey: key)
            ?? ImageFile.downsample(lightURL(of: first), maxPixel: displaySize).map({ UIImage(cgImage: $0) }) else { return nil }
        cache.setObject(image, forKey: key)
        return TripPhoto(image: image, takenOn: CalendarDay(date: first.takenAt, timeZone: first.timeZone))
    }

    // MARK: - Export

    func shareURL(of photo: Photo) async -> URL? {
        if let videoURL = videoURL(of: photo) { return videoURL }
        let lightURL = lightURL(of: photo)
        if !exists(lightURL) {
            await makeLight(of: photo).value
        }
        return exists(lightURL) ? lightURL : nil
    }

    func exportOriginals() async {
        guard !isExporting else { return }
        isExporting = true
        defer { isExporting = false }
        for photo in all where !photo.isDraft && !photo.isExported && photo.source != .library && photo.authorID == session.user?.id {
            let originalURL = originalURL(of: photo)
            guard exists(originalURL) else { continue }
            let assetID = await PhotoLibrary.save(
                originalURL,
                isVideo: photo.kind == .video,
                takenAt: photo.takenAt,
                point: photo.point
            )
            guard let assetID else { return }
            guard var current = all.first(where: { $0.id == photo.id }) else { continue }
            current.isExported = true
            current.assetID = assetID.isEmpty ? nil : assetID
            try? store.save(current)
            await removeOriginalIfNeeded(of: photo)
        }
    }

    func finishImport(of photo: Photo) async {
        await lightTasks[photo.id]?.value
        await removeOriginalIfNeeded(of: photo)
    }

    private func removeOriginalIfNeeded(of photo: Photo) async {
        guard photo.kind == .photo else { return }
        if !exists(lightURL(of: photo)) {
            await makeLight(of: photo).value
        }
        guard exists(lightURL(of: photo)) else { return }
        try? FileManager.default.removeItem(at: originalURL(of: photo))
    }

    // MARK: - Files

    private func exists(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path)
    }

    private func originalURL(of photo: Photo) -> URL {
        folder.appending(path: photo.kind == .video ? "\(photo.id.uuidString).mov" : "\(photo.id.uuidString)-original")
    }

    private func lightURL(of photo: Photo) -> URL {
        folder.appending(path: "\(photo.id.uuidString).jpg")
    }
}
