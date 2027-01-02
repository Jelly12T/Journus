import Combine
import UIKit

final class TripPhotosViewModel {

    struct Author {
        let userID: String
        let name: String
        let initial: String
        let isSelected: Bool
    }

    @Published private(set) var sections: [PhotoSection] = []
    @Published private(set) var authors: [Author] = []
    @Published private(set) var isEmpty = true
    @Published private(set) var recapPhotos: [Photo] = []

    private let dependency: Dependency<TripPhotosData>
    private let router: TripPhotosRouting
    private var selectedAuthorID: String?
    private var focusPhotoID: UUID?
    private var routeTask: Task<Void, Never>?
    private var cancellables = Set<AnyCancellable>()

    private var services: AppServices { dependency.services }

    init(dependency: Dependency<TripPhotosData>, router: TripPhotosRouting) {
        self.dependency = dependency
        self.router = router
        dependency.data.focusPhoto
            .compactMap { $0 }
            .sink { [weak self] in self?.focus(on: $0) }
            .store(in: &cancellables)
        services.photos.publisher.map { _ in }
            .merge(
                with: services.trips.tripsPublisher.map { _ in },
                services.places.publisher.map { _ in },
                services.reactions.publisher
            )
            .sink { [weak self] in self?.refresh() }
            .store(in: &cancellables)
    }

    // MARK: - Content

    var countText: String { "\(sections.reduce(0) { $0 + $1.photos.count }) ảnh" }

    func refresh() {
        let tripID = dependency.data.tripID
        let userID = services.session.user?.id
        guard let trip = services.trips.trips.first(where: { $0.id == tripID }) else { return }
        let photos = services.photos.all.filter { $0.tripID == tripID && $0.isVisible(to: userID) }
        isEmpty = photos.isEmpty
        authors = trip.activeMembers.compactMap { member in
            member.userID.map {
                Author(
                    userID: $0,
                    name: $0 == userID ? "bạn" : member.displayName,
                    initial: member.initial,
                    isSelected: $0 == selectedAuthorID
                )
            }
        }
        sections = PhotoGrouping.sections(
            of: photos.filter { selectedAuthorID == nil || $0.authorID == selectedAuthorID },
            places: services.places.all.filter { $0.tripID == tripID },
            trip: trip,
            likes: services.reactions.likeCounts
        )
        recapPhotos = trip.phase() == .finished ? Self.recapPhotos(in: photos) : []
        prepareRecap()
    }

    private static func recapPhotos(in photos: [Photo]) -> [Photo] {
        Array(photos.filter { $0.visibility == .group }.sorted { $0.takenAt < $1.takenAt }.prefix(4))
    }

    // Tìm đường sẵn để bấm vào là xem được ngay
    private func prepareRecap() {
        guard !recapPhotos.isEmpty, routeTask == nil else { return }
        guard let recap = RecapSceneLoader(services: services).recap(ofTrip: dependency.data.tripID), recap.hasRoute else { return }
        routeTask = Task { [routes = services.routes] in _ = await routes.legs(of: recap) }
    }

    func timeText(of photo: Photo) -> String {
        let day = CalendarDay(date: photo.takenAt, timeZone: photo.timeZone)
        guard day == CalendarDay(date: Date(), timeZone: photo.timeZone) else { return day.shortText }
        return Place.timeText(photo.takenAt.minuteOfDay(in: photo.timeZone))
    }

    func image(for photo: Photo) async -> UIImage? {
        await services.photos.loadImage(for: photo)
    }

    private func focus(on photoID: UUID) {
        focusPhotoID = photoID
        selectedAuthorID = nil
        refresh()
    }

    // Tìm trong phần lưới đang hiện vì lưới nhận dữ liệu trễ một nhịp. Chưa có thì giữ lại cho lần sau
    func takeFocusPath(in sections: [PhotoSection]) -> IndexPath? {
        guard let id = focusPhotoID else { return nil }
        for (section, item) in sections.enumerated() {
            if let index = item.photos.firstIndex(where: { $0.id == id }) {
                focusPhotoID = nil
                return IndexPath(item: index, section: section)
            }
        }
        return nil
    }

    // MARK: - Actions

    func toggleAuthor(_ author: Author) {
        selectedAuthorID = selectedAuthorID == author.userID ? nil : author.userID
        refresh()
    }

    func openPhoto(_ photo: Photo) {
        let data = PhotoDetailData(tripID: dependency.data.tripID, photoID: photo.id, authorID: selectedAuthorID)
        router.openPhoto(with: dependency.with(data))
    }

    func openRecap() {
        router.openRecap(with: dependency.with(RecapData(tripID: dependency.data.tripID)))
    }

    func capture() {
        dependency.data.onCapture()
    }
}
