import Combine
import UIKit

final class HomeViewModel {

    struct Item {
        let trip: Trip
        let phase: TripPhase
        let exitTitle: String
        let cover: UIImage?
        let subtitle: String
    }

    struct Content {
        var items: [Item] = []
        var loosePhotos: [Photo] = []
        var initial = "?"

        var hasOngoingTrip: Bool { items.contains { $0.phase.isOngoing } }
    }

    @Published private(set) var inviteStatus = ""
    @Published private(set) var content = Content()

    private let dependency: Dependency<HomeData>
    private let router: HomeRouting
    private var cancellables = Set<AnyCancellable>()

    private var services: AppServices { dependency.services }

    init(dependency: Dependency<HomeData>, router: HomeRouting) {
        self.dependency = dependency
        self.router = router
        services.trips.tripsPublisher
            .sink { [weak self] in self?.show($0) }
            .store(in: &cancellables)
    }

    // MARK: - Trips

    func refresh() {
        show(services.trips.trips)
    }

    private func show(_ trips: [Trip]) {
        let now = Date()
        let userID = services.session.user?.id
        let items = TripSorter.featuredFirst(trips.filter { $0.isVisible(to: userID) }, now: now).map { trip in
            let phase = trip.phase(now: now)
            return Item(
                trip: trip,
                phase: phase,
                exitTitle: trip.exit(for: userID).title,
                cover: services.photos.cover(of: trip),
                subtitle: nextPlaceText(of: trip, phase: phase, now: now) ?? trip.dates?.text ?? "Ngày đi: chưa chốt"
            )
        }
        content = Content(
            items: items,
            loosePhotos: services.photos.loosePhotos(of: userID).sorted { $0.takenAt > $1.takenAt },
            initial: services.session.user?.displayName?.first?.uppercased() ?? "?"
        )
    }

    private func nextPlaceText(of trip: Trip, phase: TripPhase, now: Date) -> String? {
        guard phase.isOngoing else { return nil }
        let userID = services.session.user?.id
        let visited = services.photos.all.filter { $0.isVisible(to: userID) }.compactMap(\.placeID)
        guard let place = services.places.next(in: trip, visited: Set(visited), now: now) else { return nil }
        let time = place.minuteOfDay.map { String(format: ", %02d:%02d", $0 / 60, $0 % 60) } ?? ""
        return "Tiếp theo: \(place.name)\(time)"
    }

    func image(for photo: Photo) async -> UIImage? {
        await services.photos.loadImage(for: photo)
    }

    // MARK: - Actions

    func pasteInvite(_ text: String?) {
        guard let text, let link = InviteLink(text: text) else {
            inviteStatus = "Đây không phải link mời"
            return
        }
        inviteStatus = ""
        router.openInvite(with: dependency.with(InviteData(link: link)))
    }

    func createTrip() {
        router.openNewTrip(with: dependency.with(TripNewData()))
    }

    func openTrip(_ trip: Trip) {
        router.openTrip(with: dependency.with(TripData(tripID: trip.id)))
    }

    func exitTrip(_ trip: Trip) {
        router.openExitTrip(with: dependency.with(ExitTripData(trip: trip, onExit: {})))
    }

    func openCamera() {
        router.openCamera(with: dependency.with(CameraData(tripID: nil)))
    }

    func openLoosePhotos() {
        router.openLoosePhotos(with: dependency.with(LoosePhotosData()))
    }

    func openAccount() {
        router.openAccount(with: dependency.with(AccountData()))
    }
}
