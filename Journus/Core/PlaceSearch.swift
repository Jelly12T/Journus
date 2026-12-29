import MapKit

protocol PlaceSearching: AnyObject {
    func search(_ text: String, near point: GeoPoint?) async throws -> [FoundPlace]
    func nearby(_ point: GeoPoint) async throws -> [FoundPlace]
    func place(from link: URL) async throws -> FoundPlace?
}

// MARK: - ApplePlaceSearch

final class ApplePlaceSearch: PlaceSearching {

    // Đơn vị mét
    private let searchSpan: CLLocationDistance = 30_000
    private let nearbyRadius: CLLocationDistance = 2_000

    func search(_ text: String, near point: GeoPoint?) async throws -> [FoundPlace] {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = text
        if let point {
            request.region = MKCoordinateRegion(
                center: point.coordinate,
                latitudinalMeters: searchSpan,
                longitudinalMeters: searchSpan
            )
        }
        return try await start(MKLocalSearch(request: request))
    }

    func nearby(_ point: GeoPoint) async throws -> [FoundPlace] {
        let request = MKLocalPointsOfInterestRequest(center: point.coordinate, radius: nearbyRadius)
        return try await start(MKLocalSearch(request: request))
            .sorted { $0.point.distance(to: point) < $1.point.distance(to: point) }
    }

    private func start(_ search: MKLocalSearch) async throws -> [FoundPlace] {
        try await withCheckedThrowingContinuation { continuation in
            search.start { response, error in
                if let response {
                    continuation.resume(returning: response.mapItems.compactMap(Self.found))
                } else if (error as? MKError)?.code == .placemarkNotFound {
                    continuation.resume(returning: [])
                } else {
                    continuation.resume(throwing: error ?? MKError(.unknown))
                }
            }
        }
    }

    private static func found(_ item: MKMapItem) -> FoundPlace? {
        guard let name = item.name else { return nil }
        let placemark = item.placemark
        let parts = [placemark.thoroughfare, placemark.subLocality ?? placemark.locality].compactMap { $0 }
        return FoundPlace(
            name: name,
            address: parts.isEmpty ? nil : parts.joined(separator: ", "),
            point: GeoPoint(latitude: placemark.coordinate.latitude, longitude: placemark.coordinate.longitude),
            mapRef: item.identifier?.rawValue,
            isStay: item.pointOfInterestCategory == .hotel,
            timeZone: item.timeZone
        )
    }

    // MARK: - Link

    func place(from link: URL) async throws -> FoundPlace? {
        guard MapLink.isSupported(link) else { return nil }
        var parsed = MapLink(url: link)
        if parsed.point == nil {
            let (_, response) = try await URLSession.shared.data(from: link)
            if let url = response.url, MapLink.isSupported(url) {
                parsed = MapLink(url: url)
            }
        }
        if let point = parsed.point {
            let name = if let name = parsed.name { name } else { await PlaceNamer().name(at: point) }
            return FoundPlace(name: name ?? "Nơi đã ghim", address: nil, point: point)
        }
        guard let name = parsed.name else { return nil }
        return try await search(name, near: nil).first
    }
}

// MARK: - GeoPoint

extension GeoPoint {
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}
