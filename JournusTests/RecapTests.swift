import AVFoundation
import CoreImage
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

    @Test func routeFitsInsideMap() throws {
        let points = [GeoPoint(latitude: 10.77, longitude: 106.70), GeoPoint(latitude: 11.94, longitude: 108.45), GeoPoint(latitude: 12.24, longitude: 109.19)]
        let path = RecapPath(legs: makeLegs(points), stays: [], map: RecapMap(points: points))
        let xs = path.nodes.map(\.position.x), ys = path.nodes.map(\.position.y)
        let left = try #require(xs.min()), right = try #require(xs.max())
        let top = try #require(ys.min()), bottom = try #require(ys.max())
        #expect(right - left <= 701)
        #expect(abs((left + right) / 2 - RecapMap.size.width / 2) < 1)
        #expect(abs((top + bottom) / 2 - RecapMap.size.height / 2) < 1)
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

    // MARK: - Video

    private func makeScene(count: Int) throws -> RecapScene {
        let places = (0..<count).map { place("\($0)", at: 11.9 + Double($0) * 0.02) }
        let recap = try #require(makeRecap(places, places.enumerated().map { photo(at: $1, minute: Double($0) * 60) }))
        let legs = recap.hasRoute ? makeLegs(places.map(\.point)) : []
        let path = recap.hasRoute ? RecapPath(legs: legs, stays: [], map: RecapMap(points: places.map(\.point))) : nil
        return RecapScene(recap: recap, path: path, map: nil, images: [:], videos: [:], director: RecapDirector(recap: recap, path: path, legs: legs))
    }

    @Test(arguments: [2, 3])
    func exportsVerticalVideoWithoutMetadata(count: Int) async throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).mp4")
        defer { try? FileManager.default.removeItem(at: url) }
        var progress: [Double] = []
        try await RecapVideoExporter(frameRate: 2).export(makeScene(count: count), cover: nil, to: url) { progress.append($0) }
        let asset = AVURLAsset(url: url)
        let track = try #require(try await asset.loadTracks(withMediaType: .video).first)
        #expect(try await track.load(.naturalSize) == CGSize(width: 1080, height: 1920))
        #expect(abs(try await asset.load(.duration).seconds - 35) < 0.01)
        #expect(try await asset.load(.metadata).isEmpty)
        #expect(progress.last == 1)
        #expect(progress == progress.sorted())
    }

    @Test func cancelStopsExport() async throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).mp4")
        let scene = try makeScene(count: 3)
        let task = Task { try await RecapVideoExporter().export(scene, cover: nil, to: url) { _ in } }
        try await Task.sleep(for: .milliseconds(300))
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func videoFileNameIsSafe() throws {
        let url = try RecapVideoFile.make(named: "Hồi ức Huế 1/2: Tết")
        #expect(url.lastPathComponent == "Hồi ức Huế 1-2- Tết.mp4")
    }

    // iPhone quay dọc vẫn ghi hình nằm ngang kèm lệnh xoay, nửa trái của hình phải lên trên
    @Test func clipKeepsPhoneRotation() async throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).mov")
        defer { try? FileManager.default.removeItem(at: url) }
        try await writeRotatedClip(to: url)
        let reader = RecapClipReader(url: url)
        let image = try #require(await reader.image(at: 0.2))
        #expect(image.width == 320 && image.height == 640)
        #expect(isRed(image, atY: 100))
        #expect(!isRed(image, atY: 540))
        // Quá 3 giây thì quay lại từ đầu chứ không hết hình
        #expect(await reader.image(at: 3.4) != nil)
    }

    private func writeRotatedClip(to url: URL) async throws {
        let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 640, AVVideoHeightKey: 320
        ])
        input.transform = CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: 320, ty: 0)
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: nil)
        writer.add(input)
        try #require(writer.startWriting())
        writer.startSession(atSourceTime: .zero)
        for index in 0..<8 {
            while !input.isReadyForMoreMediaData { try await Task.sleep(for: .milliseconds(2)) }
            var buffer: CVPixelBuffer?
            CVPixelBufferCreate(nil, 640, 320, kCVPixelFormatType_32BGRA, [kCVPixelBufferIOSurfacePropertiesKey: [:]] as CFDictionary, &buffer)
            let picture = try #require(buffer)
            CIContext().render(
                CIImage(color: .red).cropped(to: CGRect(x: 0, y: 0, width: 320, height: 320))
                    .composited(over: CIImage(color: .blue).cropped(to: CGRect(x: 0, y: 0, width: 640, height: 320))),
                to: picture
            )
            #expect(adaptor.append(picture, withPresentationTime: CMTime(value: Int64(index), timescale: 2)))
        }
        input.markAsFinished()
        await withCheckedContinuation { continuation in
            writer.finishWriting { @Sendable in continuation.resume() }
        }
    }

    private func isRed(_ image: CGImage, atY y: Int) -> Bool {
        guard let strip = image.cropping(to: CGRect(x: 100, y: y, width: 1, height: 1)) else { return false }
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = CGContext(
            data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        )
        context?.draw(strip, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return pixel[0] > 180 && pixel[2] < 80
    }
}
