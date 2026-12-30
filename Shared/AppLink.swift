import Foundation

// Link mà widget dùng để mở app
nonisolated enum AppLink: Equatable {
    case camera
    case trip(UUID, photoID: UUID?)

    private static let photoItem = "photo"

    init?(url: URL) {
        guard url.scheme?.lowercased() == "journus" else { return nil }
        switch url.host() {
        case "camera":
            self = .camera
        case "trip":
            guard let tripID = UUID(uuidString: url.lastPathComponent) else { return nil }
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
            let photoID = items?.first { $0.name == Self.photoItem }?.value.flatMap(UUID.init)
            self = .trip(tripID, photoID: photoID)
        default:
            return nil
        }
    }

    var url: URL? {
        var components = URLComponents()
        components.scheme = "journus"
        switch self {
        case .camera:
            components.host = "camera"
        case .trip(let tripID, let photoID):
            components.host = "trip"
            components.path = "/\(tripID.uuidString)"
            components.queryItems = photoID.map { [URLQueryItem(name: Self.photoItem, value: $0.uuidString)] }
        }
        return components.url
    }
}
