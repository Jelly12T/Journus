import Combine
import Foundation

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
        let tripID = dependency.data.tripID
        let userID = dependency.services.session.user?.id
        let hasPhotos = dependency.services.photos.all.contains { $0.tripID == tripID && $0.isVisible(to: userID) }
        tab = hasPhotos ? .photos : .plan
        services.trips.tripsPublisher
            .compactMap { trips in trips.first { $0.id == tripID }?.name }
            .sink { [weak self] in self?.name = $0 }
            .store(in: &cancellables)
    }

    // MARK: - Tabs

    var showsAddButton: Bool { tab != .plan }

    func select(_ tab: Tab) {
        self.tab = tab
    }

    func add() {
        switch tab {
        case .photos: router.openImport()
        case .plan: router.openPlaceAdd()
        case .money: router.openMoneyAdd()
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
        router.openPlaceAdd()
    }

    func inviteFriends() {
        router.openInvite(with: dependency.with(InviteFriendsData(tripID: tripID, closeTitle: "Để sau")))
    }
}
