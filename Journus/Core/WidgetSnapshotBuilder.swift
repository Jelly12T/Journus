import Foundation

struct WidgetSnapshotBuilder {

    let trips: [Trip]
    let places: [Place]
    let photos: [Photo]
    let userID: String?
    var now = Date()

    func snapshot() -> WidgetSnapshot {
        let visible = TripSorter.sorted(trips.filter { $0.isVisible(to: userID) }, now: now)
        // Đủ dùng tới lần mở app sau: chuyến sắp đi có thể tới ngày, chuyến đang đi có thể kết thúc
        let ongoing = visible.filter { $0.phase(now: now).isOngoing }
        let finished = visible.filter { $0.phase(now: now) == .finished }.prefix(2)
        let others = visible.filter { !$0.phase(now: now).isOngoing && $0.phase(now: now) != .finished }.prefix(3)
        return WidgetSnapshot(trips: (ongoing + others + finished).map(item))
    }

    private func item(of trip: Trip) -> WidgetSnapshot.Trip {
        let today = CalendarDay(date: now, timeZone: trip.timeZone)
        let photos = photos.filter { $0.tripID == trip.id && $0.isVisible(to: userID) }
        let shared = photos.filter { $0.visibility == .group }
        return WidgetSnapshot.Trip(
            id: trip.id,
            name: trip.name,
            datesText: trip.dates?.text ?? "Ngày đi: chưa chốt",
            start: trip.dates?.start.date(in: trip.timeZone),
            end: trip.dates?.end.adding(days: 1).date(in: trip.timeZone),
            coverName: trip.coverPhotoID ?? shared.min { $0.takenAt < $1.takenAt }?.id.uuidString,
            shot: shared.max { $0.takenAt < $1.takenAt }.map { shot(of: $0, in: trip) },
            todayCount: photos.count { CalendarDay(date: $0.takenAt, timeZone: trip.timeZone) == today },
            todayEnd: today.adding(days: 1).date(in: trip.timeZone)
        )
    }

    private func shot(of photo: Photo, in trip: Trip) -> WidgetSnapshot.Shot {
        let name = trip.name(of: photo.authorID, for: userID)
        return WidgetSnapshot.Shot(
            photoID: photo.id,
            imageName: photo.id.uuidString,
            authorName: name,
            authorInitial: trip.member(of: photo.authorID)?.initial ?? name.prefix(1).uppercased(),
            isMine: photo.authorID == userID,
            caption: photo.caption,
            placeName: places.first { $0.id == photo.placeID }?.name,
            takenAt: photo.takenAt
        )
    }
}
