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

    private let dependency: Dependency<TripPhotosData>
    private let router: TripPhotosRouting
    private var selectedAuthorID: String?
    private var focusPhotoID: UUID?
    private var cancellables = Set<AnyCancellable>()

    private var services: AppServices { dependency.services }

    init(dependency: Dependency<TripPhotosData>, router: TripPhotosRouting) {
        self.dependency = dependency
        self.router = router
        focusPhotoID = dependency.data.focusPhotoID
        services.photos.publisher.map { _ in }
            .merge(with: services.trips.tripsPublisher.map { _ in })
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
            places: services.places.places(in: tripID),
            trip: trip
        )
    }

    func timeText(of photo: Photo) -> String {
        let day = CalendarDay(date: photo.takenAt, timeZone: photo.timeZone)
        guard day == CalendarDay(date: Date(), timeZone: photo.timeZone) else { return day.shortText }
        let parts = Calendar.gregorian(in: photo.timeZone).dateComponents([.hour, .minute], from: photo.takenAt)
        return String(format: "%02d:%02d", parts.hour ?? 0, parts.minute ?? 0)
    }

    func image(for photo: Photo) async -> UIImage? {
        await services.photos.loadImage(for: photo)
    }

    func takeFocusPath() -> IndexPath? {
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

    func openPhoto() {
        router.openPhoto()
    }

    func capture() {
        dependency.data.onCapture()
    }
}
