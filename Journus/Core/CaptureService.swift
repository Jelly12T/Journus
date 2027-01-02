import Foundation

enum CaptureTarget {
    case loose
    case trip(Trip, PlaceMatch)
    case outsideDates(Trip, Place?)

    var trip: Trip? {
        switch self {
        case .loose: nil
        case .trip(let trip, _), .outsideDates(let trip, _): trip
        }
    }
}

// MARK: - CaptureService

final class CaptureService {

    private let session: SessionStoring
    private let trips: TripStoring
    private let places: PlaceStoring
    private let photos: PhotoServicing
    private let namer: PlaceNaming

    init(
        session: SessionStoring,
        trips: TripStoring,
        places: PlaceStoring,
        photos: PhotoServicing,
        namer: PlaceNaming
    ) {
        self.session = session
        self.trips = trips
        self.places = places
        self.photos = photos
        self.namer = namer
    }

    // MARK: - Target

    func target(at point: GeoPoint?, openedIn tripID: UUID?, date: Date = Date()) -> CaptureTarget {
        let opened = trips.trips.first { $0.id == tripID }
        guard let trip = opened ?? activeTrip(at: point, date: date) else { return .loose }
        guard trip.phase(now: date).isOngoing else {
            return .outsideDates(trip, point.flatMap { places.places(in: trip.id).nearest(to: $0) })
        }
        let matcher = PlaceMatcher(
            places: places.places(in: trip.id),
            photos: photos.all.filter { $0.tripID == trip.id && $0.authorID == session.user?.id },
            timeZone: trip.timeZone
        )
        return .trip(trip, matcher.match(point: point, at: date))
    }

    private func activeTrip(at point: GeoPoint?, date: Date) -> Trip? {
        let userID = session.user?.id
        let ongoing = TripSorter.sorted(trips.trips, now: date).filter { trip in
            trip.isVisible(to: userID) && trip.phase(now: date).isOngoing
        }
        guard ongoing.count > 1, let point else { return ongoing.first }
        func distance(_ trip: Trip) -> Double {
            places.places(in: trip.id).map { $0.point.distance(to: point) }.min() ?? .infinity
        }
        return ongoing.min { distance($0) < distance($1) }
    }

    // MARK: - Capture

    func capture(
        _ media: CapturedMedia,
        point: GeoPoint?,
        openedIn tripID: UUID?,
        walkInName: String?,
        date: Date = Date()
    ) throws -> Photo {
        let userID = session.user?.id
        let target = target(at: point, openedIn: tripID, date: date)
        let sharesPhotos = target.trip.map { $0.member(of: userID)?.sharesPhotos ?? true } ?? false
        var photo = Photo(
            kind: media.kind,
            tripID: target.trip?.id,
            authorID: userID,
            takenAt: date,
            timeZone: target.trip?.timeZone ?? .current,
            point: point,
            visibility: sharesPhotos ? .group : .onlyMe
        )
        try photos.add(photo, media: media)
        switch target {
        case .loose:
            return photo
        case .outsideDates(_, let place):
            photo.placeID = place?.id
        case .trip(let trip, let match):
            photo.placeID = try? placeID(for: match, trip: trip, point: point, walkInName: walkInName, date: date)
        }
        if photo.placeID != nil {
            try? photos.save(photo)
        }
        return photo
    }

    // MARK: - Finish

    func send(_ photoID: UUID, at date: Date = Date()) throws {
        guard var photo = photo(photoID), photo.isDraft else { return }
        photo.isDraft = false
        photo.releaseAt = photo.visibility == .group ? date : nil
        try photos.save(photo)
    }

    func sendDrafts() {
        for photo in photos.all where photo.isDraft {
            try? send(photo.id)
        }
    }

    func discard(_ photoID: UUID) {
        guard let photo = photo(photoID), photo.isDraft else { return }
        photos.remove { $0.id == photoID }
        photo.placeID.map(removeEmptyWalkIn)
    }

    func remove(_ photoID: UUID) {
        guard let photo = photo(photoID) else { return }
        photos.remove { $0.id == photoID }
        photo.placeID.map(removeEmptyWalkIn)
    }

    private func removeEmptyWalkIn(_ placeID: UUID) {
        guard !photos.all.contains(where: { $0.placeID == placeID }) else { return }
        try? places.remove { $0.id == placeID && $0.source == .walkIn }
    }

    private func placeID(
        for match: PlaceMatch,
        trip: Trip,
        point: GeoPoint?,
        walkInName: String?,
        date: Date
    ) throws -> UUID? {
        switch match {
        case .today(let place):
            return place.id
        case .otherDay(let place):
            return try addWalkIn(name: place.name, needsName: place.needsName, trip: trip, point: place.point, date: date)
        case .walkIn:
            guard let point else { return nil }
            return try addWalkIn(
                name: walkInName ?? Place.walkInName,
                needsName: walkInName == nil,
                trip: trip,
                point: point,
                date: date
            )
        case .unknown:
            return nil
        }
    }

    private func addWalkIn(name: String, needsName: Bool, trip: Trip, point: GeoPoint, date: Date) throws -> UUID {
        let day = CalendarDay(date: date, timeZone: trip.timeZone)
        let place = Place(
            tripID: trip.id,
            name: name,
            point: point,
            day: day,
            order: places.nextOrder(in: trip.id, day: day),
            source: .walkIn,
            needsName: needsName
        )
        try places.save(place)
        return place.id
    }

    // MARK: - Loose photos

    func move(_ photoIDs: Set<UUID>, toTrip tripID: UUID) throws {
        let moving = photos.all.filter { photoIDs.contains($0.id) && $0.tripID == nil }
        guard !moving.isEmpty, let trip = trips.trips.first(where: { $0.id == tripID }) else { return }
        let userID = session.user?.id
        let sharesPhotos = trip.member(of: userID)?.sharesPhotos ?? true
        let items = moving.map { ImportItem(id: $0.id.uuidString, takenAt: $0.takenAt, point: $0.point, kind: $0.kind) }
        let plan = ImportPlanner(trip: trip, places: places.places(in: tripID)).plan(items)
        var placeIDs: [String: UUID] = [:]
        for group in plan.groups {
            guard let place = group.place else { continue }
            if group.isNewPlace { try places.save(place) }
            group.items.forEach { placeIDs[$0.id] = place.id }
        }
        for var photo in moving {
            photo.tripID = tripID
            photo.placeID = placeIDs[photo.id.uuidString]
            photo.authorID = photo.authorID ?? userID
            photo.visibility = sharesPhotos ? .group : .onlyMe
            photo.releaseAt = sharesPhotos ? Date() : nil
            try photos.save(photo)
        }
    }

    func moveOut(_ photoIDs: Set<UUID>) throws {
        for var photo in photos.all where photoIDs.contains(photo.id) {
            let placeID = photo.placeID
            photo.tripID = nil
            photo.placeID = nil
            photo.visibility = .onlyMe
            photo.releaseAt = nil
            photo.upload = .queued
            try photos.save(photo)
            placeID.map(removeEmptyWalkIn)
        }
    }

    // MARK: - Edit

    func photo(_ id: UUID) -> Photo? {
        photos.all.first { $0.id == id }
    }

    func place(of photo: Photo) -> Place? {
        photo.placeID.flatMap { id in places.all.first { $0.id == id } }
    }

    func places(for photo: Photo) -> [Place] {
        photo.tripID.map(places.places) ?? []
    }

    func changePlace(of photoID: UUID, to placeID: UUID) throws {
        guard var photo = photo(photoID), photo.placeID != placeID else { return }
        let oldPlaceID = photo.placeID
        photo.placeID = placeID
        photo.isPlaceChosenByUser = true
        try photos.save(photo)
        oldPlaceID.map(removeEmptyWalkIn)
    }

    func setVisibility(_ visibility: Photo.Visibility, of photoID: UUID) throws {
        guard var photo = photo(photoID), photo.tripID != nil else { return }
        photo.visibility = visibility
        if !photo.isDraft {
            photo.releaseAt = visibility == .group ? Date() : nil
        }
        try photos.save(photo)
    }

    func setCaption(_ caption: String, of photoID: UUID) throws {
        guard var photo = photo(photoID), photo.caption != caption else { return }
        photo.caption = caption
        try photos.save(photo)
    }

    // MARK: - Names

    func name(at point: GeoPoint) async -> String? {
        await namer.name(at: point)
    }

    func fillMissingNames() async {
        for place in places.all where place.needsName {
            guard let name = await namer.name(at: place.point),
                  var current = places.all.first(where: { $0.id == place.id }), current.needsName else { continue }
            current.name = name
            current.needsName = false
            try? places.save(current)
        }
    }
}
