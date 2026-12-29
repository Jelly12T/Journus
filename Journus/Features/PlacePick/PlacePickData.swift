import Foundation

struct PlacePickData {

    struct Item {
        let id: UUID
        let name: String
        let detail: String?
        let isSelected: Bool
    }

    let items: [Item]
    let onPick: (UUID) -> Void
}

// MARK: - Items

extension PlacePickData {
    static func items(for places: [Place], selectedID: UUID?) -> [Item] {
        places
            .sorted { sortKey(of: $0) < sortKey(of: $1) }
            .map { place in
                let detail = [place.day?.chipText, place.timeText].compactMap { $0 }.joined(separator: ", ")
                return Item(
                    id: place.id,
                    name: place.name,
                    detail: detail.isEmpty ? nil : detail,
                    isSelected: place.id == selectedID
                )
            }
    }

    private static func sortKey(of place: Place) -> (CalendarDay, Int, Int) {
        (place.day ?? CalendarDay(year: 9999, month: 1, day: 1), place.minuteOfDay ?? .max, place.order)
    }
}
