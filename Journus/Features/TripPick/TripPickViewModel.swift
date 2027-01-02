import UIKit

final class TripPickViewModel {

    struct Item {
        let name: String
        let detail: String
        let cover: UIImage?
    }

    let items: [Item]

    private let dependency: Dependency<TripPickData>
    private let router: TripPickRouting

    init(dependency: Dependency<TripPickData>, router: TripPickRouting) {
        self.dependency = dependency
        self.router = router
        items = dependency.data.trips.map { trip in
            Item(name: trip.name, detail: Self.detail(of: trip), cover: dependency.services.photos.cover(of: trip))
        }
    }

    private static func detail(of trip: Trip) -> String {
        guard let dates = trip.dates else { return "Chưa chốt ngày" }
        return trip.phase() == .finished ? "Tháng \(dates.start.month)" : dates.text
    }

    // MARK: - Actions

    func pick(at index: Int) {
        let data = dependency.data
        router.close { data.onPick(data.trips[index]) }
    }

    func create() {
        router.close(completion: dependency.data.onCreate)
    }
}
