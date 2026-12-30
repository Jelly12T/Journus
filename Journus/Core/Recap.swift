import Foundation

struct Recap {

    struct Stop {
        // Trống khi chỉ chiếu lần lượt từng ảnh
        let place: Place?
        let shots: [Photo]
        let arrival: Date
        let departure: Date
        // Tổng số ảnh của chuyến tính tới lúc rời nơi này
        let photoCount: Int
    }

    let trip: Trip
    let stops: [Stop]
    let stays: [GeoPoint]
    let dayCount: Int
    let placeCount: Int
    let photoCount: Int

    var hasRoute: Bool { stops.allSatisfy { $0.place != nil } }
}

// MARK: - RecapLeg

struct RecapLeg {
    let points: [GeoPoint]
    let isDashed: Bool

    // Đơn vị mét
    var length: Double { zip(points, points.dropFirst()).map { $0.distance(to: $1) }.reduce(0, +) }
    var isFar: Bool {
        guard let first = points.first, let last = points.last else { return false }
        return first.distance(to: last) > AppDefaults.farLegDistance
    }
}

extension RouteFinding {
    func legs(of recap: Recap) async -> [RecapLeg] {
        let points = recap.stops.compactMap { $0.place?.point }
        var legs: [RecapLeg] = []
        for (from, to) in zip(points, points.dropFirst()) {
            let isFar = from.distance(to: to) > AppDefaults.farLegDistance
            let route = isFar ? nil : await route(from: from, to: to)
            // Đường của Apple bắt đầu ở mép đường nên nối thêm hai đầu cho khớp với nơi
            legs.append(RecapLeg(points: route.map { [from] + $0 + [to] } ?? [from, to], isDashed: route == nil))
        }
        return legs
    }
}

// MARK: - RecapBuilder

struct RecapBuilder {

    let trip: Trip
    let places: [Place]
    let photos: [Photo]
    let likes: [UUID: Int]

    private var shared: [Photo] {
        photos.filter { $0.visibility == .group && !$0.isDraft }.sorted { $0.takenAt < $1.takenAt }
    }

    func recap() -> Recap? {
        let shared = shared
        guard !shared.isEmpty else { return nil }
        let days = Set(shared.map { CalendarDay(date: $0.takenAt, timeZone: trip.timeZone) })
        let visits = visits(of: shared)
        return Recap(
            trip: trip,
            stops: visits.count < AppDefaults.recapMinStops ? slides(of: shared) : stops(of: visits, in: shared),
            stays: places.filter(\.isStay).map(\.point),
            dayCount: trip.dates?.days.count ?? days.count,
            placeCount: visits.count,
            photoCount: shared.count
        )
    }

    // MARK: - Places

    // Chỗ ở không vào hồi ức
    private func visits(of shared: [Photo]) -> [(place: Place, photos: [Photo])] {
        let known = Dictionary(places.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let located = shared.filter { $0.placeID.flatMap { known[$0] } != nil }
        let groups = Dictionary(grouping: shared) { photo -> UUID? in
            if let id = photo.placeID, known[id] != nil { return id }
            return nearestPlaceID(to: photo.takenAt, in: located)
        }
        return groups.compactMap { id, photos in
            guard let place = id.flatMap({ known[$0] }), !place.isStay else { return nil }
            return (place, photos)
        }
    }

    private func nearestPlaceID(to date: Date, in located: [Photo]) -> UUID? {
        func gap(_ photo: Photo) -> TimeInterval { abs(photo.takenAt.timeIntervalSince(date)) }
        let nearest = located.min { gap($0) < gap($1) }
        return nearest.flatMap { gap($0) <= AppDefaults.recentPlaceWindow ? $0.placeID : nil }
    }

    private func stops(of visits: [(place: Place, photos: [Photo])], in shared: [Photo]) -> [Recap.Stop] {
        let chosen = visits
            .sorted { ($1.photos.count, $0.photos[0].takenAt) < ($0.photos.count, $1.photos[0].takenAt) }
            .prefix(AppDefaults.recapMaxStops)
            .sorted { $0.photos[0].takenAt < $1.photos[0].takenAt }
        return chosen.enumerated().map { index, visit in
            stop(
                at: visit.place,
                shots: Array(mostLiked(visit.photos).prefix(AppDefaults.recapMaxShotsPerStop)),
                from: visit.photos,
                in: shared,
                isLast: index == chosen.count - 1
            )
        }
    }

    // MARK: - Slides

    private func slides(of shared: [Photo]) -> [Recap.Stop] {
        let chosen = mostLiked(shared).prefix(AppDefaults.recapMaxSlides).sorted { $0.takenAt < $1.takenAt }
        return chosen.enumerated().map { index, photo in
            stop(at: nil, shots: [photo], from: [photo], in: shared, isLast: index == chosen.count - 1)
        }
    }

    // MARK: - Helpers

    private func stop(at place: Place?, shots: [Photo], from photos: [Photo], in shared: [Photo], isLast: Bool) -> Recap.Stop {
        let arrival = photos[0].takenAt
        let departure = photos[photos.count - 1].takenAt
        return Recap.Stop(
            place: place,
            shots: shots,
            arrival: arrival,
            departure: departure,
            photoCount: isLast ? shared.count : shared.filter { $0.takenAt <= departure }.count
        )
    }

    private func mostLiked(_ photos: [Photo]) -> [Photo] {
        photos.sorted { (likes[$1.id] ?? 0, $0.takenAt) < (likes[$0.id] ?? 0, $1.takenAt) }
    }
}
