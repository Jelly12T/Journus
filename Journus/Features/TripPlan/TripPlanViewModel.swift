import Combine
import Foundation

final class TripPlanViewModel {

    @Published private(set) var trip: Trip?

    private let dependency: Dependency<TripPlanData>
    private let router: TripPlanRouting
    private var cancellables = Set<AnyCancellable>()

    init(dependency: Dependency<TripPlanData>, router: TripPlanRouting) {
        self.dependency = dependency
        self.router = router
        let tripID = dependency.data.tripID
        dependency.services.trips.tripsPublisher
            .map { trips in trips.first { $0.id == tripID } }
            .sink { [weak self] in self?.trip = $0 }
            .store(in: &cancellables)
    }

    // MARK: - Texts

    func countdown(for trip: Trip) -> (number: String, caption: String)? {
        switch trip.phase() {
        case .idea: nil
        case .upcoming(let daysLeft): ("\(daysLeft)", "ngày nữa là đi")
        case .ongoing(let day, let total): ("\(day)", "là ngày hôm nay, trên \(total) ngày")
        case .finished: ("\(placeCount(of: trip))", "nơi trong lịch trình")
        }
    }

    func addTitle(for trip: Trip) -> String {
        placeCount(of: trip) == 0 ? "Thêm nơi đầu tiên" : "Thêm nơi"
    }

    private func placeCount(of trip: Trip) -> Int {
        dependency.services.places.places(in: trip.id).count
    }

    func canPickDates(of trip: Trip) -> Bool {
        trip.exit(for: dependency.services.session.user?.id) == .delete
    }

    // MARK: - Actions

    func pickDates() {
        guard let trip, canPickDates(of: trip) else { return }
        let data = TripDatesData(dates: trip.dates) { [weak self] dates in
            do {
                try self?.dependency.services.changeDates(of: trip, to: dates)
            } catch {
                self?.router.showError("Chưa lưu được. Bạn thử lại nhé.")
            }
        }
        router.openDates(with: dependency.with(data))
    }

    func addPlace() {
        dependency.data.onAddPlace()
    }

    func inviteFriends() {
        dependency.data.onInvite()
    }
}
