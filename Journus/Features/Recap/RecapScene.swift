import MapKit

// Mọi thứ cần để vẽ hồi ức, đã tải sẵn
struct RecapScene {
    let recap: Recap
    let path: RecapPath?
    let map: CGImage?
    let images: [UUID: UIImage]
    let videos: [UUID: URL]
    let director: RecapDirector
}

// MARK: - Texts

extension RecapScene {

    struct Stat {
        let value: String
        let title: String
    }

    var stats: [Stat] {
        var stats = [Stat(value: "\(recap.dayCount)", title: "ngày")]
        if recap.placeCount > 0 { stats.append(Stat(value: "\(recap.placeCount)", title: "nơi")) }
        if let path { stats.append(Stat(value: "~\(Int(path.kilometers.rounded()))", title: "km")) }
        return stats + [Stat(value: "\(recap.photoCount)", title: "ảnh")]
    }

    func clockText(of frame: RecapFrame) -> String {
        let parts = Calendar.gregorian(in: recap.trip.timeZone).dateComponents([.day, .month, .year, .hour, .minute], from: frame.date)
        return String(
            format: "%02d %02d '%02d  %02d:%02d",
            parts.day ?? 0, parts.month ?? 0, (parts.year ?? 0) % 100, parts.hour ?? 0, parts.minute ?? 0
        )
    }

    // Trống khi không có đường đi
    func kilometersText(of frame: RecapFrame) -> String? {
        guard let path else { return nil }
        let done = path.length > 0 ? Double(frame.distance / path.length) : 0
        return String(format: "%.1f", path.kilometers * done).replacingOccurrences(of: ".", with: ",")
    }
}

// MARK: - RecapSceneLoader

struct RecapSceneLoader {

    let services: AppServices
    // Đủ nét cho thẻ ảnh lớn nhất, đơn vị pixel
    private let imageSize: CGFloat = 1_000

    func recap(ofTrip tripID: UUID) -> Recap? {
        guard let trip = services.trips.trips.first(where: { $0.id == tripID }) else { return nil }
        return RecapBuilder(
            trip: trip,
            places: services.places.places(in: tripID),
            photos: services.photos.all.filter { $0.tripID == tripID },
            likes: services.reactions.likeCounts
        ).recap()
    }

    func scene(of recap: Recap) async -> RecapScene {
        async let pictures = images(of: recap)
        let legs = recap.hasRoute ? await services.routes.legs(of: recap) : []
        var path: RecapPath?
        var map: CGImage?
        if recap.hasRoute {
            let recapMap = RecapMap(points: legs.flatMap(\.points))
            path = RecapPath(legs: legs, stays: recap.stays, map: recapMap)
            map = await Self.snapshot(of: recapMap)?.recapMap(background: UIColor.background.cgColor)
        }
        let photos = recap.stops.flatMap(\.shots)
        return RecapScene(
            recap: recap,
            path: path,
            map: map,
            images: await pictures,
            videos: photos.reduce(into: [:]) { $0[$1.id] = services.photos.videoURL(of: $1) },
            director: RecapDirector(recap: recap, path: path, legs: legs)
        )
    }

    private func images(of recap: Recap) async -> [UUID: UIImage] {
        var images: [UUID: UIImage] = [:]
        for photo in recap.stops.flatMap(\.shots) {
            guard let image = await services.photos.loadImage(for: photo) else { continue }
            let ratio = min(1, imageSize / max(image.size.width, image.size.height, 1))
            let size = CGSize(width: image.size.width * ratio, height: image.size.height * ratio)
            images[photo.id] = await image.byPreparingThumbnail(ofSize: size) ?? image
        }
        return images
    }

    // Mất mạng thì không có bản đồ, đường đi vẫn vẽ trên nền tối
    private static func snapshot(of map: RecapMap) async -> UIImage? {
        let configuration = MKStandardMapConfiguration(elevationStyle: .flat, emphasisStyle: .muted)
        configuration.pointOfInterestFilter = .excludingAll
        let options = MKMapSnapshotter.Options()
        options.preferredConfiguration = configuration
        options.size = RecapMap.size
        options.mapRect = map.mapRect
        options.traitCollection = UITraitCollection {
            $0.userInterfaceStyle = .dark
            $0.displayScale = 2
        }
        let snapshotter = MKMapSnapshotter(options: options)
        return await withCheckedContinuation { continuation in
            snapshotter.start { snapshot, _ in
                continuation.resume(returning: snapshot?.image)
            }
        }
    }
}
