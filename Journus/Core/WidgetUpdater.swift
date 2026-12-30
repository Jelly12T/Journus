import Combine
import UIKit
import WidgetKit

// Chép ảnh mới nhất và số liệu sang vùng chung mỗi khi dữ liệu đổi
final class WidgetUpdater {

    private let session: SessionStoring
    private let trips: TripStoring
    private let places: PlaceStoring
    private let photos: PhotoServicing
    private let store: WidgetStore?
    private let reload: () -> Void
    private var task: Task<Void, Never>?
    private var cancellables = Set<AnyCancellable>()
    // Đủ nét cho ảnh dọc trong widget vừa trên máy lớn nhất, đơn vị pixel
    private let imageSize: CGFloat = 1_500

    init(
        session: SessionStoring,
        trips: TripStoring,
        places: PlaceStoring,
        photos: PhotoServicing,
        store: WidgetStore? = WidgetStore(),
        reload: @escaping () -> Void = { WidgetCenter.shared.reloadAllTimelines() }
    ) {
        self.session = session
        self.trips = trips
        self.places = places
        self.photos = photos
        self.store = store
        self.reload = reload
    }

    func start() {
        Publishers.Merge3(
            trips.tripsPublisher.map { _ in },
            places.publisher.map { _ in },
            photos.publisher.map { _ in }
        )
        .debounce(for: .milliseconds(200), scheduler: RunLoop.main)
        .sink { [weak self] in self?.update() }
        .store(in: &cancellables)
    }

    // MARK: - Update

    func update() {
        guard let store else { return }
        let previous = task
        previous?.cancel()
        // Vừa chụp xong là thoát app thì vẫn kịp ghi
        let background = UIApplication.shared.beginBackgroundTask()
        task = Task { [weak self] in
            await previous?.value
            if !Task.isCancelled { await self?.write(to: store) }
            UIApplication.shared.endBackgroundTask(background)
        }
    }

    func write(to store: WidgetStore) async {
        let snapshot = WidgetSnapshotBuilder(
            trips: trips.trips,
            places: places.all,
            photos: photos.all,
            userID: session.user?.id
        ).snapshot()
        let names = Set(snapshot.trips.flatMap { [$0.coverName, $0.shot?.imageName] }.compactMap { $0 })
        var hasNewImage = false
        for name in names where !store.hasImage(named: name) {
            guard let image = await image(named: name) else { continue }
            guard !Task.isCancelled else { return }
            let isSaved = await Self.save(image, named: name, maxSize: imageSize, to: store)
            hasNewImage = hasNewImage || isSaved
        }
        guard !Task.isCancelled else { return }
        if store.load() != snapshot {
            guard (try? store.save(snapshot)) != nil else { return }
        } else if !hasNewImage {
            return
        }
        store.removeImages(except: names)
        reload()
    }

    // MARK: - Images

    private func image(named name: String) async -> UIImage? {
        guard let photo = photos.all.first(where: { $0.id.uuidString == name }) else { return UIImage(named: name) }
        return await photos.loadImage(for: photo)
    }

    private nonisolated static func save(_ image: UIImage, named name: String, maxSize: CGFloat, to store: WidgetStore) async -> Bool {
        let pixels = CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
        let ratio = min(1, maxSize / max(pixels.width, pixels.height, 1))
        let size = CGSize(width: pixels.width * ratio, height: pixels.height * ratio)
        // Nén JPEG 80%
        guard let data = await image.byPreparingThumbnail(ofSize: size)?.jpegData(compressionQuality: 0.8) else { return false }
        return (try? store.saveImage(data, named: name)) != nil
    }
}
