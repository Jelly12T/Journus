import MapKit

protocol RouteFinding: AnyObject {
    func route(from: GeoPoint, to: GeoPoint) async -> [GeoPoint]?
}

// MARK: - AppleRouteFinder

final class AppleRouteFinder: RouteFinding {

    private struct Route: Codable, Identifiable {
        let id: String
        let points: [GeoPoint]
    }

    private let store: JSONFileStore<Route>
    // Gần hơn thì tìm đường đi bộ, đơn vị mét
    private let walkingDistance: Double = 1_000
    private let timeout: Duration = .seconds(8)

    init(fileURL: URL = URL.cachesDirectory.appending(path: "routes.json")) {
        store = JSONFileStore(fileURL: fileURL)
    }

    func route(from: GeoPoint, to: GeoPoint) async -> [GeoPoint]? {
        let id = "\(from.latitude),\(from.longitude)-\(to.latitude),\(to.longitude)"
        if let saved = store.items.first(where: { $0.id == id }) { return saved.points }
        guard let points = await find(from: from, to: to), points.count > 1 else { return nil }
        try? store.save(Route(id: id, points: points))
        return points
    }

    private func find(from: GeoPoint, to: GeoPoint) async -> [GeoPoint]? {
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: from.coordinate))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: to.coordinate))
        request.transportType = from.distance(to: to) < walkingDistance ? .walking : .automobile
        let directions = MKDirections(request: request)
        let limit = Task {
            try await Task.sleep(for: timeout)
            directions.cancel()
        }
        defer { limit.cancel() }
        return await withCheckedContinuation { continuation in
            directions.calculate { response, _ in
                continuation.resume(returning: response?.routes.first.map { Self.points(of: $0.polyline) })
            }
        }
    }

    private nonisolated static func points(of line: MKPolyline) -> [GeoPoint] {
        let all = UnsafeBufferPointer(start: line.points(), count: line.pointCount)
        return all.map { GeoPoint(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude) }
    }
}
