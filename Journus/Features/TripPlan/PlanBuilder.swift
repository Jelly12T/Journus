import Foundation

struct PlanRow {
    let place: Place
    let timeText: String
    let photo: Photo?
    let isNext: Bool
    let isSkipped: Bool
}

// MARK: - PlanBuilder

struct PlanBuilder {

    let trip: Trip
    let places: [Place]
    let photos: [Photo]
    let nextID: UUID?
    let today: CalendarDay

    func days() -> [CalendarDay?] {
        guard let dates = trip.dates else { return [] }
        let hasUndated = places.contains { $0.day == nil }
        return dates.days + (hasUndated ? [nil] : [])
    }

    func rows(on day: CalendarDay?) -> [PlanRow] {
        let photosByPlace = Dictionary(grouping: photos) { $0.placeID }
        return places
            .filter { $0.day == day }
            .map { place in (place: place, photos: photosByPlace[place.id] ?? []) }
            .map { item in (item.place, item.photos, minute(of: item.place, photos: item.photos)) }
            .sorted { ($0.2 ?? .max, $0.0.order) < ($1.2 ?? .max, $1.0.order) }
            .map { place, photos, minute in
                PlanRow(
                    place: place,
                    timeText: minute.map(Place.timeText) ?? "",
                    photo: photos.max { $0.takenAt < $1.takenAt },
                    isNext: place.id == nextID,
                    isSkipped: place.isSkipped || (photos.isEmpty && place.day.map { $0 < today } ?? false)
                )
            }
    }

    private func minute(of place: Place, photos: [Photo]) -> Int? {
        if let minute = place.minuteOfDay { return minute }
        guard let first = photos.map(\.takenAt).min() else { return nil }
        let parts = Calendar.gregorian(in: trip.timeZone).dateComponents([.hour, .minute], from: first)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }
}
