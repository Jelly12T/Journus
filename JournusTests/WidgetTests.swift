import Combine
import Foundation
import Testing
import UIKit
@testable import Journus

struct WidgetTests {

    private let zone = TimeZone(identifier: "Asia/Ho_Chi_Minh") ?? .gmt
    private let me = Member(userID: "me", displayName: "Lan", role: .owner)
    private let friend = Member(userID: "ha", displayName: "Hà")
    // 12:00 ngày 27/12/2026
    private var noon: Date { day(27).date(in: zone).addingTimeInterval(12 * 3_600) }

    private func day(_ day: Int) -> CalendarDay { CalendarDay(year: 2026, month: 12, day: day) }

    private func trip(_ name: String, _ start: Int, _ end: Int, cover: String? = nil) -> Trip {
        Trip(name: name, dates: TripDateRange(start: day(start), end: day(end)), timeZone: zone, coverPhotoID: cover, members: [me, friend])
    }

    private func photo(
        _ trip: Trip,
        by author: String = "ha",
        minutesAgo: Double,
        visibility: Photo.Visibility = .group,
        isDraft: Bool = false,
        caption: String = "",
        place: Place? = nil
    ) -> Photo {
        var photo = Photo(kind: .photo, tripID: trip.id, authorID: author, takenAt: noon.addingTimeInterval(-minutesAgo * 60), timeZone: zone, point: nil, visibility: visibility)
        photo.isDraft = isDraft
        photo.caption = caption
        photo.placeID = place?.id
        return photo
    }

    private func snapshot(_ trips: [Trip], _ photos: [Photo] = [], places: [Place] = []) -> WidgetSnapshot {
        WidgetSnapshotBuilder(trips: trips, places: places, photos: photos, userID: "me", now: noon).snapshot()
    }

    private func ongoing(_ snapshot: WidgetSnapshot, at date: Date? = nil) -> WidgetSnapshot.Trip? {
        guard case .ongoing(let trip) = snapshot.content(at: date ?? noon) else { return nil }
        return trip
    }

    // MARK: - Photo

    @Test func showsNewestGroupPhoto() throws {
        let dalat = trip("Đà Lạt", 25, 28)
        let newest = photo(dalat, minutesAgo: 5, caption: "đẹp xỉu!")
        let photos = [
            photo(dalat, minutesAgo: 60),
            newest,
            photo(dalat, by: "me", minutesAgo: 1, visibility: .onlyMe),
            photo(dalat, by: "me", minutesAgo: 0, isDraft: true)
        ]
        let shown = try #require(ongoing(snapshot([dalat], photos)))
        let shot = try #require(shown.shot)
        #expect(shot.photoID == newest.id)
        #expect(shot.title(in: shown) == "đẹp xỉu!")
        #expect(shot.subtitle(at: noon) == "Hà, 5 phút trước")
        #expect(shot.authorInitial == "H")
        // Ảnh riêng của mình vẫn tính vào số ảnh hôm nay, ảnh chưa gửi thì không
        #expect(shown.photoCount(at: noon) == 3)
    }

    @Test func myPhotoShowsPlaceName() throws {
        let dalat = trip("Đà Lạt", 25, 28)
        let station = Place(tripID: dalat.id, name: "Ga Đà Lạt", point: GeoPoint(latitude: 11.94, longitude: 108.45), day: day(27), order: 0, source: .planned)
        let mine = photo(dalat, by: "me", minutesAgo: 2, caption: "đường ray", place: station)
        let shown = try #require(ongoing(snapshot([dalat], [mine], places: [station])))
        let shot = try #require(shown.shot)
        #expect(shot.title(in: shown) == "Ga Đà Lạt")
        #expect(shot.subtitle(at: noon) == "Bạn vừa chụp")
        #expect(shot.subtitle(at: noon.addingTimeInterval(3 * 3_600)) == "Bạn, 3 giờ trước")
        #expect(shot.authorInitial == "L")
    }

    @Test func friendPhotoWithoutNoteFallsBack() throws {
        let dalat = trip("Đà Lạt", 25, 28)
        let shown = try #require(ongoing(snapshot([dalat], [photo(dalat, minutesAgo: 0)])))
        #expect(shown.shot?.title(in: shown) == "Đà Lạt")
        #expect(shown.shot?.subtitle(at: noon) == "Hà, vừa xong")
    }

    // MARK: - Trip

    @Test func countStartsOverAtMidnight() throws {
        let dalat = trip("Đà Lạt", 25, 28)
        let snapshot = snapshot([dalat], [photo(dalat, minutesAgo: 5), photo(dalat, minutesAgo: 24 * 60)])
        #expect(ongoing(snapshot)?.photoCount(at: noon) == 1)
        let tomorrow = day(28).date(in: zone)
        #expect(ongoing(snapshot, at: tomorrow)?.photoCount(at: tomorrow) == 0)
        #expect(snapshot.refreshDates(from: noon).contains(tomorrow))
    }

    @Test func tripEndsWithoutOpeningApp() {
        let dalat = trip("Đà Lạt", 25, 27)
        let photos = [photo(dalat, minutesAgo: 90), photo(dalat, minutesAgo: 5)]
        let snapshot = snapshot([dalat], photos)
        let after = day(28).date(in: zone)
        guard case .cover(let shown) = snapshot.content(at: after) else {
            Issue.record("Chuyến hết ngày thì phải hiện ảnh bìa")
            return
        }
        #expect(shown.coverName == photos[0].id.uuidString)
        #expect(snapshot.refreshDates(from: noon).contains(after))
    }

    @Test func coverComesFromNearestTripWithPhotos() {
        let old = trip("Huế", 1, 3, cover: "a"), recent = trip("Hội An", 10, 12, cover: "b"), empty = trip("Sa Pa", 20, 21)
        let next = Trip(name: "Tết", dates: nil, members: [me])
        guard case .cover(let shown) = snapshot([old, recent, empty, next]).content(at: noon) else {
            Issue.record("Không có chuyến đang đi thì phải hiện ảnh bìa")
            return
        }
        #expect(shown.name == "Hội An")
    }

    @Test func noTripShowsEmpty() {
        #expect(snapshot([]).content(at: noon) == .empty)
        var left = trip("Đà Lạt", 25, 28)
        left.members[0].leftAt = noon
        #expect(snapshot([left]).content(at: noon) == .empty)
    }

    @Test func refreshDatesStaySmallAndSorted() {
        let dalat = trip("Đà Lạt", 25, 28)
        for minutes in [0.0, 30, 600, 3_000] {
            let dates = snapshot([dalat], [photo(dalat, minutesAgo: minutes)]).refreshDates(from: noon)
            #expect(dates.first == noon)
            #expect(dates == dates.sorted())
            #expect(dates.count <= 50)
        }
    }

    // MARK: - Link

    @Test func linksRoundTrip() throws {
        let links: [AppLink] = [.camera, .trip(UUID(), photoID: nil), .trip(UUID(), photoID: UUID())]
        for link in links {
            #expect(AppLink(url: try #require(link.url)) == link)
        }
        #expect(AppLink(url: try #require(URL(string: "journus://invite/abc"))) == nil)
        #expect(AppLink(url: try #require(URL(string: "journus://trip/abc"))) == nil)
    }

    // MARK: - Files

    @Test func updaterCopiesImagesAndRemovesPrivateOnes() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let session = SessionStore(defaults: try #require(UserDefaults(suiteName: UUID().uuidString)))
        session.user = User(id: "me", displayName: "Lan")
        let trips = TripStore(fileURL: folder.appending(path: "trips.json"))
        let photos = PhotoService(session: session, folder: folder.appending(path: "photos"))
        let today = CalendarDay(date: Date(), timeZone: zone)
        let dalat = Trip(name: "Đà Lạt", dates: TripDateRange(start: today, end: today), timeZone: zone, members: [me])
        try trips.save(dalat)
        var shot = Photo(kind: .photo, tripID: dalat.id, authorID: "me", takenAt: Date(), timeZone: zone, point: nil, visibility: .group)
        shot.isDraft = false
        let picture = UIGraphicsImageRenderer(size: CGSize(width: 900, height: 600)).image { context in
            UIColor.orange.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 900, height: 600))
        }
        try photos.add(shot, media: .photo(try #require(picture.jpegData(compressionQuality: 0.9))))

        let store = WidgetStore(folder: folder.appending(path: "widget"))
        var reloads = 0
        let updater = WidgetUpdater(
            session: session, trips: trips, places: PlaceStore(fileURL: folder.appending(path: "places.json")),
            photos: photos, store: store, reload: { reloads += 1 }
        )
        await updater.write(to: store)
        #expect(store.load()?.trips.first?.shot?.photoID == shot.id)
        let image = try #require(UIImage(contentsOfFile: store.imageURL(named: shot.id.uuidString).path))
        #expect(max(image.size.width, image.size.height) <= 1_500)
        // Không có gì mới thì không bắt widget vẽ lại
        await updater.write(to: store)
        #expect(reloads == 1)

        shot.visibility = .onlyMe
        try photos.save(shot)
        await updater.write(to: store)
        #expect(store.load()?.trips.first?.shot == nil)
        #expect(!store.hasImage(named: shot.id.uuidString))
        #expect(reloads == 2)
    }

    // Ảnh lớn hơn khung thì iOS không vẽ widget
    @Test(arguments: [CGSize(width: 900, height: 1_200), CGSize(width: 3_000, height: 500), CGSize(width: 40, height: 90)])
    func croppedImageMatchesWidgetSize(source: CGSize) throws {
        let image = UIGraphicsImageRenderer(size: source).image { $0.fill(CGRect(origin: .zero, size: source)) }
        for size in [CGSize(width: 148, height: 148), CGSize(width: 350, height: 164)] {
            let cropped = image.cropped(toFill: size)
            #expect(cropped.size == size)
            #expect(cropped.scale == UIGraphicsImageRendererFormat.preferred().scale)
        }
    }
}
