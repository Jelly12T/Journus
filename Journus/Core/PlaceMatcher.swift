import Foundation

enum PlaceMatch {
    case today(Place)
    case otherDay(Place)
    case walkIn
    case unknown
}

struct PlaceMatcher {

    let places: [Place]
    let photos: [Photo]
    let timeZone: TimeZone

    func match(point: GeoPoint?, at date: Date) -> PlaceMatch {
        guard let point else { return matchByTime(at: date) }
        if let place = recentlyChosen(near: point, at: date) {
            return .today(place)
        }
        let today = CalendarDay(date: date, timeZone: timeZone)
        if let place = bestToday(places.filter { $0.day == today }, near: point, at: date) {
            return .today(place)
        }
        if let place = nearest(places.filter { $0.day != today }, to: point) {
            return .otherDay(place)
        }
        return .walkIn
    }

    // MARK: - Rules

    private func matchByTime(at date: Date) -> PlaceMatch {
        let recent = photos.filter { isRecent($0, at: date) }.max { $0.takenAt < $1.takenAt }
        guard let place = place(of: recent) else { return .unknown }
        return .today(place)
    }

    private func recentlyChosen(near point: GeoPoint, at date: Date) -> Place? {
        let chosen = photos
            .filter { $0.isPlaceChosenByUser && isRecent($0, at: date) }
            .max { $0.takenAt < $1.takenAt }
        guard let photoPoint = chosen?.point, photoPoint.distance(to: point) < AppDefaults.placeRadius else { return nil }
        return place(of: chosen)
    }

    private func bestToday(_ places: [Place], near point: GeoPoint, at date: Date) -> Place? {
        guard let nearest = nearest(places, to: point) else { return nil }
        let rivals = places.filter {
            $0.minuteOfDay != nil
                && $0.point.distance(to: nearest.point) < AppDefaults.nearbyPlaceDistance
                && $0.point.distance(to: point) <= AppDefaults.placeRadius
        }
        let parts = Calendar.gregorian(in: timeZone).dateComponents([.hour, .minute], from: date)
        let now = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        return rivals.min { gap($0, now: now) < gap($1, now: now) } ?? nearest
    }

    // MARK: - Helpers

    private func nearest(_ places: [Place], to point: GeoPoint) -> Place? {
        places
            .filter { $0.point.distance(to: point) <= AppDefaults.placeRadius }
            .min { $0.point.distance(to: point) < $1.point.distance(to: point) }
    }

    private func gap(_ place: Place, now: Int) -> Int {
        abs((place.minuteOfDay ?? .max) - now)
    }

    private func isRecent(_ photo: Photo, at date: Date) -> Bool {
        photo.placeID != nil && (0...AppDefaults.recentPlaceWindow).contains(date.timeIntervalSince(photo.takenAt))
    }

    private func place(of photo: Photo?) -> Place? {
        guard let id = photo?.placeID else { return nil }
        return places.first { $0.id == id }
    }
}
