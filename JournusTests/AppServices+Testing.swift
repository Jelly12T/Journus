import Foundation
import Testing
@testable import Journus

extension AppServices {

    static func testing(in folder: URL) throws -> AppServices {
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let session = SessionStore(defaults: defaults)
        session.user = User(id: "me", displayName: "Lan")
        let trips = TripStore(fileURL: folder.appending(path: "trips.json"))
        let places = PlaceStore(fileURL: folder.appending(path: "places.json"))
        let photos = PhotoService(session: session, folder: folder.appending(path: "photos"))
        return AppServices(
            auth: DevAuthService(),
            session: session,
            trips: trips,
            places: places,
            photos: photos,
            reactions: ReactionStore(folder: folder),
            expenses: ExpenseStore(folder: folder),
            importer: PhotoImporter(),
            placeSearch: ApplePlaceSearch(),
            routes: AppleRouteFinder(fileURL: folder.appending(path: "routes.json")),
            location: LocationService(),
            capture: CaptureService(session: session, trips: trips, places: places, photos: photos, namer: PlaceNamer()),
            invite: MockInviteService(session: session, trips: trips),
            onboarding: OnboardingService(defaults: defaults),
            notifications: NotificationSettingsStore(defaults: defaults)
        )
    }
}
