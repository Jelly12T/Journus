import CoreLocation

nonisolated struct GeoPoint: Codable, Hashable {
    let latitude: Double
    let longitude: Double

    func distance(to other: GeoPoint) -> Double {
        CLLocation(latitude: latitude, longitude: longitude)
            .distance(from: CLLocation(latitude: other.latitude, longitude: other.longitude))
    }
}
