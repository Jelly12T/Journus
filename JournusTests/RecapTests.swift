import Foundation
import Testing
@testable import Journus

struct RecapTests {

    private let trip = Trip(name: "Đà Lạt", dates: nil, members: [])
    private let start = Date(timeIntervalSince1970: 1_798_300_000)

    private func place(_ name: String, at latitude: Double, isStay: Bool = false) -> Place {
        var place = Place(tripID: trip.id, name: name, point: GeoPoint(latitude: latitude, longitude: 108.45), day: nil, order: 0, source: .planned)
        place.isStay = isStay
        return place
    }

    private func photo(at place: Place?, minute: Double, visibility: Photo.Visibility = .group, isDraft: Bool = false) -> Photo {
        var photo = Photo(kind: .photo, tripID: trip.id, authorID: "me", takenAt: start.addingTimeInterval(minute * 60), point: nil, visibility: visibility)
        photo.placeID = place?.id
        photo.isDraft = isDraft
        return photo
    }

    private func makeRecap(_ places: [Place], _ photos: [Photo], likes: [UUID: Int] = [:]) -> Recap? {
        RecapBuilder(trip: trip, places: places, photos: photos, likes: likes).recap()
    }

    private func makeLegs(_ points: [GeoPoint]) -> [RecapLeg] {
        zip(points, points.dropFirst()).map { RecapLeg(points: [$0, $1], isDashed: false) }
    }

    // MARK: - Photos

    @Test func privateAndDraftPhotosStayOut() throws {
        let lake = place("Hồ", at: 11.94)
        let shown = photo(at: lake, minute: 0)
        let recap = try #require(makeRecap([lake], [shown, photo(at: lake, minute: 1, visibility: .onlyMe), photo(at: lake, minute: 2, isDraft: true)]))
        #expect(recap.photoCount == 1)
        #expect(recap.stops.flatMap(\.shots).map(\.id) == [shown.id])
    }

    @Test func onlyPrivatePhotosMakeNoRecap() {
        #expect(makeRecap([], [photo(at: nil, minute: 0, visibility: .onlyMe)]) == nil)
    }

    @Test func eachStopShowsThreeMostLikedShots() throws {
        let places = [place("A", at: 11.90), place("B", at: 11.92), place("C", at: 11.94)]
        let first = (0..<5).map { photo(at: places[0], minute: Double($0)) }
        let recap = try #require(makeRecap(places, first + [photo(at: places[1], minute: 60), photo(at: places[2], minute: 120)], likes: [first[4].id: 2]))
        #expect(recap.stops[0].shots.map(\.id) == [first[4].id, first[0].id, first[1].id])
        #expect(recap.stops.map(\.photoCount) == [5, 6, 7])
    }

    @Test func photoWithoutPlaceJoinsNearestByTime() throws {
        let places = [place("A", at: 11.90), place("B", at: 11.92), place("C", at: 11.94)]
        let photos = places.enumerated().map { photo(at: $1, minute: Double($0) * 120) }
        let near = photo(at: nil, minute: 130)
        let far = photo(at: nil, minute: 180)
        let recap = try #require(makeRecap(places, photos + [near, far]))
        #expect(recap.stops[1].shots.map(\.id) == [photos[1].id, near.id])
        #expect(!recap.stops.flatMap(\.shots).map(\.id).contains(far.id))
        #expect(recap.photoCount == 5)
    }

    // MARK: - Stops

    @Test func keepsPlacesWithMostPhotosInTimeOrder() throws {
        let places = (0..<9).map { place("\($0)", at: 11.9 + Double($0) * 0.01) }
        var photos = places.enumerated().map { photo(at: $1, minute: Double($0) * 60) }
        photos.append(photo(at: places[8], minute: 481))
        let recap = try #require(makeRecap(places, photos))
        #expect(recap.stops.compactMap { $0.place?.name } == ["0", "1", "2", "3", "4", "5", "8"])
        #expect(recap.placeCount == 9)
    }

    @Test func stayIsNeverAStop() throws {
        let places = [place("A", at: 11.90), place("B", at: 11.92), place("C", at: 11.94), place("Khách sạn", at: 11.95, isStay: true)]
        let recap = try #require(makeRecap(places, places.enumerated().map { photo(at: $1, minute: Double($0) * 60) }))
        #expect(recap.stops.compactMap { $0.place?.name } == ["A", "B", "C"])
        #expect(recap.stays == [places[3].point])
    }

    @Test func fewerThanThreePlacesShowsSlides() throws {
        let places = [place("A", at: 11.90), place("B", at: 11.92)]
        let photos = [photo(at: places[0], minute: 0), photo(at: places[1], minute: 60), photo(at: nil, minute: 300)]
        let recap = try #require(makeRecap(places, photos))
        #expect(!recap.hasRoute)
        #expect(recap.stops.flatMap(\.shots).map(\.id) == photos.map(\.id))
    }

    // MARK: - Path

    @Test func hidesOnlyPartNearStay() {
        let points = [11.90, 11.94, 11.98].map { GeoPoint(latitude: $0, longitude: 108.45) }
        let stay = GeoPoint(latitude: 11.94, longitude: 108.45)
        let map = RecapMap(points: points)
        let path = RecapPath(legs: makeLegs(points), stays: [stay], map: map)
        let scale = map.position(of: points[0]).y - map.position(of: points[2]).y
        let meters = points[0].distance(to: points[2])
        let center = map.position(of: stay)
        for (from, to) in zip(path.nodes, path.nodes.dropFirst()) {
            let away = min(abs(from.position.y - center.y), abs(to.position.y - center.y)) / scale * meters
            #expect(to.isHidden || away > 299)
        }
        #expect(path.nodes.filter(\.isHidden).count < 20)
    }

    // Đoạn dài thì các điểm cách nhau hơn 300 m, chỗ ở nằm giữa hai điểm vẫn phải giấu
    @Test func hidesStayBetweenSparseNodes() {
        let points = [GeoPoint(latitude: 11.0, longitude: 108.45), GeoPoint(latitude: 11.8, longitude: 108.45)]
        let stay = GeoPoint(latitude: 11.0 + 0.8 * 40.5 / 80, longitude: 108.45)
        let path = RecapPath(legs: makeLegs(points), stays: [stay], map: RecapMap(points: points))
        let hidden = path.nodes.filter(\.isHidden)
        #expect(!hidden.isEmpty)
    }

    @Test func routeFitsInsideMap() {
        let points = [GeoPoint(latitude: 10.77, longitude: 106.70), GeoPoint(latitude: 11.94, longitude: 108.45), GeoPoint(latitude: 12.24, longitude: 109.19)]
        let path = RecapPath(legs: makeLegs(points), stays: [], map: RecapMap(points: points))
        let xs = path.nodes.map(\.position.x), ys = path.nodes.map(\.position.y)
        #expect((xs.max() ?? 0) - (xs.min() ?? 0) <= 701)
        #expect(abs(((xs.max() ?? 0) + (xs.min() ?? 0)) / 2 - RecapMap.size.width / 2) < 1)
        #expect(abs(((ys.max() ?? 0) + (ys.min() ?? 0)) / 2 - RecapMap.size.height / 2) < 1)
    }

    // MARK: - Timing

    @Test(arguments: [1, 2, 3, 5, 7])
    func alwaysLastsThirtyFiveSeconds(count: Int) throws {
        let places = (0..<count).map { place("\($0)", at: 11.9 + Double($0) * 0.02) }
        let recap = try #require(makeRecap(places, places.enumerated().map { photo(at: $1, minute: Double($0) * 60) }))
        let legs = recap.hasRoute ? makeLegs(places.map(\.point)) : []
        let path = recap.hasRoute ? RecapPath(legs: legs, stays: [], map: RecapMap(points: places.map(\.point))) : nil
        let director = RecapDirector(recap: recap, path: path, legs: legs)
        #expect(director.duration == 35)
        #expect(director.stopMarks.count == count)
        #expect(director.frame(at: 0).step == .intro)
        #expect(director.frame(at: 34.9).step == .end)
        #expect(director.frame(at: 35).photoCount == count)

        // Không đi lùi, đồng hồ không chạy ngược
        let frames = stride(from: 0, through: 35, by: 0.05).map(director.frame)
        for (from, to) in zip(frames, frames.dropFirst()) {
            #expect(to.distance >= from.distance - 0.001)
            #expect(to.date >= from.date)
            #expect(to.photoCount >= from.photoCount)
        }
        #expect(frames.last?.distance == path?.length ?? 0)
    }
}
