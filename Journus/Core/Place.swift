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

// MARK: - PlaceStoring

protocol PlaceStoring: AnyObject {
    var all: [Place] { get }
    func save(_ place: Place) throws
    func remove(where shouldRemove: (Place) -> Bool) throws
}

extension PlaceStoring {
    func places(in tripID: UUID) -> [Place] {
        all.filter { $0.tripID == tripID }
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
