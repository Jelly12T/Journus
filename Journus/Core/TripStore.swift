import Combine
import Foundation

protocol TripStoring: AnyObject {
    var trips: [Trip] { get }
    var tripsPublisher: AnyPublisher<[Trip], Never> { get }
    func save(_ trip: Trip) throws
}

// MARK: - TripStore

final class TripStore: TripStoring {

    private let store: JSONFileStore<Trip>

    var trips: [Trip] { Self.existing(store.items) }
    var tripsPublisher: AnyPublisher<[Trip], Never> { store.publisher.map(Self.existing).eraseToAnyPublisher() }

    init(fileURL: URL = URL.applicationSupportDirectory.appending(path: "trips.json")) {
        store = JSONFileStore(fileURL: fileURL)
    }

    func save(_ trip: Trip) throws {
        var updated = trip
        updated.updatedAt = Date()
        try store.save(updated)
    }

    private static func existing(_ trips: [Trip]) -> [Trip] {
        trips.filter { $0.deletedAt == nil }
    }
}
