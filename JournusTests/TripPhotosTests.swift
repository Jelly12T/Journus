import Foundation
import Testing
import UIKit
@testable import Journus

struct TripPhotosTests {

    // Mở từ widget hoặc sau khi bấm Gửi: lưới chưa nạp kịp thì đợi rồi mới cuộn, không được crash
    @Test func opensAtChosenPhoto() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let services = try makeServices(in: folder)
        let zone = TimeZone(identifier: "Asia/Ho_Chi_Minh") ?? .gmt
        let today = CalendarDay(date: Date(), timeZone: zone)
        let trip = Trip(
            name: "Đà Lạt",
            dates: TripDateRange(start: today, end: today),
            timeZone: zone,
            members: [Member(userID: "me", displayName: "Lan", role: .owner)]
        )
        try services.trips.save(trip)
        let data = try #require(UIGraphicsImageRenderer(size: CGSize(width: 40, height: 30)).image { _ in }.jpegData(compressionQuality: 0.8))
        var photos: [Photo] = []
        for index in 0..<30 {
            var photo = Photo(
                kind: .photo, tripID: trip.id, authorID: "me", takenAt: Date(timeIntervalSinceNow: Double(-index)),
                timeZone: zone, point: nil, visibility: .group
            )
            photo.isDraft = false
            try services.photos.add(photo, media: .photo(data))
            photos.append(photo)
        }

        // Tấm đầu và tấm cuối thì chắc chắn có một tấm phải cuộn mới thấy
        var offsets: [CGFloat] = []
        for photo in [try #require(photos.first), try #require(photos.last)] {
            let dependency = Dependency(services: services, data: TripData(tripID: trip.id, focusPhotoID: photo.id))
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
            window.rootViewController = TripRouter.build(with: dependency)
            window.isHidden = false
            window.layoutIfNeeded()
            try await Task.sleep(for: .milliseconds(300))
            window.layoutIfNeeded()
            let grid = try #require(Self.firstView(UICollectionView.self, in: window) { $0.numberOfSections > 0 })
            offsets.append(grid.contentOffset.y)
            window.isHidden = true
        }
        #expect(abs(offsets[0] - offsets[1]) > 300)
    }

    // MARK: - Helpers

    private static func firstView<View: UIView>(_ type: View.Type, in root: UIView, where matches: (View) -> Bool) -> View? {
        if let view = root as? View, matches(view) { return view }
        return root.subviews.compactMap { firstView(type, in: $0, where: matches) }.first
    }

    private func makeServices(in folder: URL) throws -> AppServices {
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
            onboarding: OnboardingService(defaults: defaults)
        )
    }
}
