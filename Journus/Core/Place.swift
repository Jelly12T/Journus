import Combine
import Foundation

struct Place: Codable, Identifiable {

    enum Source: String, Codable {
        case planned
        case walkIn
    }

    static let walkInName = "Ghé thêm"

    let id: UUID
    let tripID: UUID
    var name: String
    var point: GeoPoint
    var mapRef: String?
    var day: CalendarDay?
    var minuteOfDay: Int?
    var order: Int
    let source: Source
    var tip: String?
    var isStay = false
    var isSkipped = false
    var needsName = false
    var removedAt: Date?
    let createdAt: Date

    init(
        tripID: UUID,
        name: String,
        point: GeoPoint,
        day: CalendarDay?,
        minuteOfDay: Int? = nil,
        order: Int,
        source: Source,
        needsName: Bool = false
    ) {
        id = UUID()
        self.tripID = tripID
        self.name = name
        self.point = point
        self.day = day
        self.minuteOfDay = minuteOfDay
        self.order = order
        self.source = source
        self.needsName = needsName
        createdAt = Date()
    }
}

// MARK: - Helpers

extension Place {
    var timeText: String? { minuteOfDay.map(Self.timeText) }

    static func timeText(_ minute: Int) -> String {
        String(format: "%02d:%02d", minute / 60, minute % 60)
    }
}

extension [Place] {
    func nearest(to point: GeoPoint) -> Place? {
        filter { $0.point.distance(to: point) <= AppDefaults.placeRadius }
            .min { $0.point.distance(to: point) < $1.point.distance(to: point) }
    }
}

// MARK: - PlaceStoring

protocol PlaceStoring: AnyObject {
    var all: [Place] { get }
    var publisher: AnyPublisher<[Place], Never> { get }
    func save(_ place: Place) throws
    func remove(where shouldRemove: (Place) -> Bool) throws
}

extension PlaceStoring {
    func places(in tripID: UUID) -> [Place] {
        all.filter { $0.tripID == tripID && $0.removedAt == nil }
    }

    func nextOrder(in tripID: UUID, day: CalendarDay?) -> Int {
        (places(in: tripID).filter { $0.day == day }.map(\.order).max() ?? 0) + 1
    }

    func duplicate(of found: FoundPlace, in tripID: UUID, day: CalendarDay?) -> Place? {
        places(in: tripID).first { place in
            guard place.day == day else { return false }
            if let mapRef = found.mapRef, mapRef == place.mapRef { return true }
            return place.name.searchKey == found.name.searchKey
                && place.point.distance(to: found.point) < AppDefaults.duplicatePlaceDistance
        }
    }

    func next(in trip: Trip, visited: Set<UUID>, now: Date = Date()) -> Place? {
        let today = CalendarDay(date: now, timeZone: trip.timeZone)
        return places(in: trip.id)
            .filter { $0.day == today && !$0.isSkipped && $0.source == .planned && !visited.contains($0.id) }
            .min { ($0.minuteOfDay ?? .max, $0.order) < ($1.minuteOfDay ?? .max, $1.order) }
    }
}

// MARK: - PlaceStore

final class PlaceStore: PlaceStoring {

    private let store: JSONFileStore<Place>

    var all: [Place] { store.items }
    var publisher: AnyPublisher<[Place], Never> { store.publisher }

    init(fileURL: URL = URL.applicationSupportDirectory.appending(path: "places.json")) {
        store = JSONFileStore(fileURL: fileURL)
    }

    func save(_ place: Place) throws {
        try store.save(place)
    }

    func remove(where shouldRemove: (Place) -> Bool) throws {
        try store.remove(where: shouldRemove)
    }
}
