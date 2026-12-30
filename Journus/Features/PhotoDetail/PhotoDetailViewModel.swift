import Combine
import UIKit

final class PhotoDetailViewModel {

    struct Content {
        let position: String
        let caption: String
        let author: String
        let likeCount: Int
        let isLiked: Bool
        let commentCount: Int
        let showsMenu: Bool
    }

    @Published private(set) var photos: [Photo] = []
    @Published private(set) var content: Content?

    private let dependency: Dependency<PhotoDetailData>
    private let router: PhotoDetailRouting
    private var currentID: UUID
    private var index = 0
    private var cancellables = Set<AnyCancellable>()

    private var services: AppServices { dependency.services }
    private var userID: String? { services.session.user?.id }
    private var trip: Trip? { services.trips.trips.first { $0.id == dependency.data.tripID } }
    private var photo: Photo? { photos.first { $0.id == currentID } }

    init(dependency: Dependency<PhotoDetailData>, router: PhotoDetailRouting) {
        self.dependency = dependency
        self.router = router
        currentID = dependency.data.photoID
        services.photos.publisher.map { _ in }
            .merge(with: services.reactions.publisher, services.places.publisher.map { _ in })
            .sink { [weak self] in self?.refresh() }
            .store(in: &cancellables)
    }

    // MARK: - Content

    var currentIndex: Int { index }
    var cover: UIImage? { services.cover(ofTrip: dependency.data.tripID) }

    private func refresh() {
        let data = dependency.data
        let list = services.photos.all
            .filter { photo in
                photo.tripID == data.tripID && photo.isVisible(to: userID)
                    && (data.authorID == nil || photo.authorID == data.authorID)
            }
            .sorted { ($0.takenAt, $0.id.uuidString) > ($1.takenAt, $1.id.uuidString) }
        guard !list.isEmpty else { return router.close() }
        index = list.firstIndex { $0.id == currentID } ?? min(index, list.count - 1)
        currentID = list[index].id
        photos = list
        showContent()
    }

    private func showContent() {
        guard let photo, let trip else { return }
        let isMine = photo.authorID == userID
        let place = services.capture.place(of: photo).map { " ở \($0.name)" } ?? ""
        let onlyMe = photo.visibility == .onlyMe ? ", chỉ mình bạn thấy" : ""
        content = Content(
            position: "\(index + 1) trên \(photos.count)",
            caption: photo.caption,
            author: "\(trip.name(of: photo.authorID, for: userID)) chụp\(place)\(onlyMe)",
            likeCount: services.reactions.likeCounts[photo.id] ?? 0,
            isLiked: services.reactions.isLiked(photo.id, by: userID),
            commentCount: services.reactions.comments(of: photo.id).count,
            showsMenu: isMine || trip.exit(for: userID) == .delete
        )
    }

    func show(at index: Int) {
        guard photos.indices.contains(index), index != self.index else { return }
        self.index = index
        currentID = photos[index].id
        showContent()
    }

    func image(for photo: Photo) async -> UIImage? {
        await services.photos.loadImage(for: photo)
    }

    func videoURL(of photo: Photo) -> URL? {
        services.photos.videoURL(of: photo)
    }

    // MARK: - Actions

    func toggleLike() {
        guard let userID else { return }
        perform { try services.reactions.toggleLike(currentID, by: userID) }
    }

    func openComments() {
        guard let trip else { return }
        router.openComments(with: dependency.with(PhotoCommentsData(trip: trip, photoID: currentID)))
    }

    func share() {
        guard let photo else { return }
        Task {
            guard let url = await services.photos.shareURL(of: photo) else {
                return router.showMessage("Chưa mở được tấm này.")
            }
            router.share(url)
        }
    }

    func close() {
        router.close()
    }

    // MARK: - Menu

    func openMenu() {
        guard let photo else { return }
        var items: [PhotoMenuData.Item] = []
        if photo.authorID == userID {
            let isGroup = photo.visibility == .group
            items.append(.init(title: isGroup ? "Chỉ mình tôi" : "Cho cả nhóm xem", symbol: isGroup ? "person" : "person.2") { [weak self] in
                self?.perform { try self?.services.capture.setVisibility(isGroup ? .onlyMe : .group, of: photo.id) }
            })
            if !services.capture.places(for: photo).isEmpty {
                items.append(.init(title: "Đổi nơi", symbol: "mappin.and.ellipse") { [weak self] in self?.pickPlace(for: photo) })
            }
        }
        items.append(.init(title: "Gỡ khỏi chuyến", symbol: "trash", isDanger: true) { [weak self] in
            self?.services.capture.remove(photo.id)
            self?.services.reactions.remove(ofPhotos: [photo.id])
        })
        router.openMenu(with: dependency.with(PhotoMenuData(items: items)))
    }

    private func pickPlace(for photo: Photo) {
        let data = PlacePickData(items: PlacePickData.items(for: services.capture.places(for: photo), selectedID: photo.placeID)) { [weak self] placeID in
            self?.perform { try self?.services.capture.changePlace(of: photo.id, to: placeID) }
        }
        router.openPlacePick(with: dependency.with(data))
    }

    private func perform(_ action: () throws -> Void) {
        do {
            try action()
        } catch {
            router.showMessage("Chưa lưu được. Bạn thử lại nhé.")
        }
    }
}
