import Foundation

struct ImportItem: Identifiable {
    let id: String
    let takenAt: Date
    let point: GeoPoint?
    let kind: Photo.Kind
}

struct ImportGroup {
    let place: Place?
    let isNewPlace: Bool
    var items: [ImportItem]
}

struct ImportPlan {
    var groups: [ImportGroup] = []
    var missing: [ImportItem] = []
}

// MARK: - ImportPlanner

struct ImportPlanner {

    let trip: Trip
    let places: [Place]

    func plan(_ items: [ImportItem]) -> ImportPlan {
        var plan = ImportPlan()
        var known = places
        var newIDs: Set<UUID> = []
        for item in items.sorted(by: { $0.takenAt < $1.takenAt }) {
            guard let point = item.point else {
                plan.missing.append(item)
                continue
            }
            let day = CalendarDay(date: item.takenAt, timeZone: trip.timeZone)
            var place: Place?
            if trip.dates?.contains(day) == true {
                switch PlaceMatcher(places: known, photos: [], timeZone: trip.timeZone).match(point: point, at: item.takenAt) {
                case .today(let match):
                    place = match
                case .otherDay(let match):
                    place = walkIn(name: match.name, needsName: match.needsName, point: match.point, day: day, known: known)
                case .walkIn, .unknown:
                    place = walkIn(name: Place.walkInName, needsName: true, point: point, day: day, known: known)
                }
            } else {
                place = known.nearest(to: point)
            }
            if let place, !known.contains(where: { $0.id == place.id }) {
                known.append(place)
                newIDs.insert(place.id)
            }
            if let index = plan.groups.firstIndex(where: { $0.place?.id == place?.id }) {
                plan.groups[index].items.append(item)
            } else {
                let isNew = place.map { newIDs.contains($0.id) } ?? false
                plan.groups.append(ImportGroup(place: place, isNewPlace: isNew, items: [item]))
            }
        }
        return plan
    }

    private func walkIn(name: String, needsName: Bool, point: GeoPoint, day: CalendarDay, known: [Place]) -> Place {
        Place(
            tripID: trip.id,
            name: name,
            point: point,
            day: day,
            order: (known.filter { $0.day == day }.map(\.order).max() ?? 0) + 1,
            source: .walkIn,
            needsName: needsName
        )
    }
}
