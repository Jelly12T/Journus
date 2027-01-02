import UIKit

struct Dependency<Data> {
    let services: AppServices
    let data: Data

    func with<NextData>(_ data: NextData) -> Dependency<NextData> {
        Dependency<NextData>(services: services, data: data)
    }
}

// MARK: - AppServices

struct AppServices {
    let auth: AuthServicing
    let session: SessionStoring
    let trips: TripStoring
    let places: PlaceStoring
    let photos: PhotoServicing
    let reactions: ReactionStoring
    let expenses: ExpenseStoring
    let importer: PhotoImporting
    let placeSearch: PlaceSearching
    let routes: RouteFinding
    let location: LocationServicing
    let capture: CaptureService
    let invite: InviteServicing
    let onboarding: OnboardingServicing
    let notifications: NotificationSettingsStoring

    func cover(ofTrip tripID: UUID) -> UIImage? {
        trips.trips.first { $0.id == tripID }.flatMap(photos.cover)
    }

    func exit(_ trip: Trip, removesMyPhotos: Bool = false) throws {
        let userID = session.user?.id
        let exit = trip.exit(for: userID)
        try trips.exit(trip, userID: userID)
        switch exit {
        case .delete:
            removePhotos { $0.tripID == trip.id }
            try? places.remove { $0.tripID == trip.id }
            try? expenses.remove(ofTrip: trip.id)
        case .leave where removesMyPhotos:
            removePhotos { $0.tripID == trip.id && $0.authorID == userID }
        case .leave:
            break
        }
    }

    func removePhotos(where shouldRemove: (Photo) -> Bool) {
        reactions.remove(ofPhotos: Set(photos.all.filter(shouldRemove).map(\.id)))
        photos.remove(where: shouldRemove)
    }

    func changeDates(of trip: Trip, to dates: TripDateRange?) throws {
        var updated = trip
        updated.dates = dates
        try trips.save(updated)
        for var place in places.places(in: trip.id) {
            guard let day = place.day else { continue }
            if let dates, dates.contains(day) { continue }
            place.day = nil
            try places.save(place)
        }
    }
}
