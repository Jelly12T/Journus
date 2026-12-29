import Combine
import UIKit

final class CameraDoneViewModel {

    struct Content {
        let placeTitle: String?
        let showsAudience: Bool
        let sendsToGroup: Bool
    }

    @Published private(set) var content: Content?
    @Published private(set) var image: UIImage?
    @Published private(set) var notice: String?

    private let dependency: Dependency<CameraDoneData>
    private let router: CameraDoneRouting
    private var caption = ""
    private var leftAt: Date?
    private var leaveTask: Task<Void, Never>?
    private var backgroundTask = UIBackgroundTaskIdentifier.invalid
    private var isFinished = false

    private var services: AppServices { dependency.services }
    private var photoID: UUID { dependency.data.photoID }
    private var photo: Photo? { services.capture.photo(photoID) }

    init(dependency: Dependency<CameraDoneData>, router: CameraDoneRouting) {
        self.dependency = dependency
        self.router = router
    }

    // MARK: - Content

    var stampText: String { photo?.stampText ?? "" }
    var videoURL: URL? { photo.flatMap(services.photos.videoURL) }

    func load() {
        refresh()
        Task {
            if let photo {
                image = await services.photos.loadImage(for: photo)
            }
            await services.capture.fillMissingNames()
            refresh()
        }
    }

    private func refresh() {
        guard let photo else { return }
        let hasPlaces = !services.capture.places(for: photo).isEmpty
        content = Content(
            placeTitle: services.capture.place(of: photo)?.name ?? (hasPlaces ? "Chọn nơi" : nil),
            showsAudience: photo.tripID != nil,
            sendsToGroup: photo.visibility == .group
        )
    }

    // MARK: - Edit

    func setCaption(_ text: String) {
        caption = text
    }

    func toggleAudience() {
        guard let photo else { return }
        perform { try services.capture.setVisibility(photo.visibility == .group ? .onlyMe : .group, of: photoID) }
    }

    func pickPlace() {
        guard let photo else { return }
        let photoID = photoID
        let data = PlacePickData(items: placeItems(for: photo)) { [weak self] placeID in
            self?.perform { try self?.services.capture.changePlace(of: photoID, to: placeID) }
        }
        router.openPlacePick(with: dependency.with(data))
    }

    private func placeItems(for photo: Photo) -> [PlacePickData.Item] {
        let places = services.capture.places(for: photo)
        guard let point = photo.point else {
            return places.map { .init(id: $0.id, name: $0.name, detail: nil, isSelected: $0.id == photo.placeID) }
        }
        return places
            .map { (place: $0, distance: $0.point.distance(to: point)) }
            .sorted { $0.distance < $1.distance }
            .map {
                .init(
                    id: $0.place.id,
                    name: $0.place.name,
                    detail: DistanceText.text(for: $0.distance),
                    isSelected: $0.place.id == photo.placeID
                )
            }
    }

    private func perform(_ action: () throws -> Void) {
        do {
            try action()
            notice = nil
            refresh()
        } catch {
            notice = "Chưa lưu được, bạn thử lại nhé"
        }
    }

    private func saveCaption() throws {
        let text = caption.trimmingCharacters(in: .whitespacesAndNewlines)
        try services.capture.setCaption(String(text.prefix(AppDefaults.captionMaxLength)), of: photoID)
    }

    // MARK: - Finish

    @discardableResult
    func send() -> Bool {
        guard !isFinished, let tripID = photo.map(\.tripID) else { return false }
        do {
            try saveCaption()
            try services.capture.send(photoID)
        } catch {
            notice = "Chưa lưu được, bạn thử lại nhé"
            return false
        }
        isFinished = true
        if let tripID {
            router.openTrip(with: dependency.with(TripData(tripID: tripID, focusPhotoID: photoID)))
        } else {
            router.finishLoose(with: dependency.with(TripNewData()))
        }
        return true
    }

    func discard() {
        guard !isFinished else { return }
        isFinished = true
        services.capture.discard(photoID)
        router.retake()
    }

    // MARK: - Leave

    func leaveApp() {
        guard !isFinished else { return }
        try? saveCaption()
        leftAt = Date()
        endBackgroundTask()
        backgroundTask = UIApplication.shared.beginBackgroundTask { [weak self] in self?.endBackgroundTask() }
        leaveTask = Task {
            try? await Task.sleep(for: .seconds(AppDefaults.leaveDelay))
            if !Task.isCancelled {
                try? services.capture.send(photoID)
            }
            endBackgroundTask()
        }
    }

    func comeBack() {
        leaveTask?.cancel()
        leaveTask = nil
        endBackgroundTask()
        guard let leftAt else { return }
        self.leftAt = nil
        if Date().timeIntervalSince(leftAt) >= AppDefaults.leaveDelay || photo?.isDraft == false {
            send()
        }
    }

    private func endBackgroundTask() {
        guard backgroundTask != .invalid else { return }
        UIApplication.shared.endBackgroundTask(backgroundTask)
        backgroundTask = .invalid
    }
}
