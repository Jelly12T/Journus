import Combine
import UIKit

final class TripViewModel {

    enum Tab: Int, CaseIterable {
        case photos
        case plan
        case money

        var title: String {
            switch self {
            case .photos: "Ảnh"
            case .plan: "Lịch trình"
            case .money: "Chi tiêu"
            }
        }

        var addTitle: String {
            switch self {
            case .photos: "Từ máy"
            case .plan: "Thêm nơi"
            case .money: "Khoản chi"
            }
        }

        var addSymbol: String { self == .photos ? "photo" : "plus" }
    }

    @Published private(set) var name = ""
    @Published private(set) var tab: Tab
    @Published private(set) var hasPlaces = false

    var cover: UIImage? { services.cover(ofTrip: tripID) }

    let focusPhoto: CurrentValueSubject<UUID?, Never>
    var selectedDay: CalendarDay?

    private let dependency: Dependency<TripData>
    private let router: TripRouting
    private var opensInvite: Bool
    private var cancellables = Set<AnyCancellable>()

    private var services: AppServices { dependency.services }
    private var tripID: UUID { dependency.data.tripID }

    init(dependency: Dependency<TripData>, router: TripRouting) {
        self.dependency = dependency
        self.router = router
        opensInvite = dependency.data.opensInvite
        focusPhoto = CurrentValueSubject(dependency.data.focusPhotoID)
        let tripID = dependency.data.tripID
        let userID = dependency.services.session.user?.id
        let hasPhotos = dependency.services.photos.all.contains { $0.tripID == tripID && $0.isVisible(to: userID) }
        tab = hasPhotos ? .photos : .plan
        services.trips.tripsPublisher
            .compactMap { trips in trips.first { $0.id == tripID }?.name }
            .sink { [weak self] in self?.name = $0 }
            .store(in: &cancellables)
        services.places.publisher
            .map { places in places.contains { $0.tripID == tripID && $0.removedAt == nil } }
            .removeDuplicates()
            .sink { [weak self] in self?.hasPlaces = $0 }
            .store(in: &cancellables)
    }

    // MARK: - Tabs

    func select(_ tab: Tab) {
        self.tab = tab
    }

    func add() {
        switch tab {
        case .photos: importPhotos()
        case .plan: addPlace()
        case .money: router.openExpenseAdd(with: dependency.with(ExpenseEditData(tripID: tripID)))
        }
    }

    // MARK: - Actions

    func didAppear() {
        guard opensInvite else { return }
        opensInvite = false
        inviteFriends()
    }

    func close() {
        router.close()
    }

    func openInfo() {
        router.openInfo(with: dependency.with(TripInfoData(tripID: tripID)))
    }

    func openCamera() {
        router.openCamera(with: dependency.with(CameraData(tripID: tripID)))
    }

    func addPlace() {
        router.openPlaceAdd(with: dependency.with(PlaceAddData(tripID: tripID, day: selectedDay)))
    }

    func importPhotos() {
        router.openImport(with: dependency.with(ImportPhotosData(tripID: tripID) { [weak self] in self?.tab = .photos }))
    }

    func showPhoto(_ photoID: UUID) {
        tab = .photos
        focusPhoto.send(photoID)
    }

    func inviteFriends() {
        router.openInvite(with: dependency.with(InviteFriendsData(tripID: tripID, closeTitle: "Để sau")))
    }
}
