import Combine
import Foundation

final class TripNewViewModel {

    @Published private(set) var dates: TripDateRange?
    @Published private(set) var errorMessage: String?
    @Published private(set) var isCreating = false

    var name = "" {
        didSet { errorMessage = nil }
    }

    private let dependency: Dependency<TripNewData>
    private let router: TripNewRouting

    init(dependency: Dependency<TripNewData>, router: TripNewRouting) {
        self.dependency = dependency
        self.router = router
    }

    // MARK: - Actions

    func close() {
        router.close()
    }

    func pickDates() {
        let data = TripDatesData(dates: dates) { [weak self] dates in
            self?.dates = dates
        }
        router.openDates(with: dependency.with(data))
    }

    func create() {
        let tripName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !tripName.isEmpty else {
            errorMessage = "Đặt tên chuyến trước đã."
            return
        }
        guard !isCreating else { return }
        isCreating = true
        Task {
            defer { isCreating = false }
            guard let owner = await owner() else { return }
            let trip = Trip(name: tripName, dates: dates, members: [owner])
            do {
                try dependency.services.trips.save(trip)
                moveLoosePhotos(to: trip)
                router.openTrip(with: dependency.with(TripData(tripID: trip.id, opensInvite: true)))
            } catch {
                errorMessage = "Chưa lưu được chuyến. Bạn thử lại nhé."
            }
        }
    }

    private func moveLoosePhotos(to trip: Trip) {
        let capture = dependency.services.capture
        guard !dependency.data.loosePhotoIDs.isEmpty,
              (try? capture.move(dependency.data.loosePhotoIDs, toTrip: trip.id)) != nil else { return }
        Task { await capture.fillMissingNames() }
    }

    // MARK: - Owner

    private func owner() async -> Member? {
        let session = dependency.services.session
        guard let user = session.user else { return nil }
        if let name = user.displayName {
            return Member(userID: user.id, displayName: name, role: .owner)
        }
        guard let name = await router.askDisplayName() else { return nil }
        session.user?.displayName = name
        return Member(userID: user.id, displayName: name, role: .owner)
    }
}
