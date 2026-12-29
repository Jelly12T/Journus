import CoreLocation

protocol PlaceNaming: AnyObject {
    func name(at point: GeoPoint) async -> String?
}

final class PlaceNamer: PlaceNaming {
    func name(at point: GeoPoint) async -> String? {
        let location = CLLocation(latitude: point.latitude, longitude: point.longitude)
        let placemark = try? await CLGeocoder().reverseGeocodeLocation(location, preferredLocale: Locale(identifier: "vi_VN")).first
        return placemark?.areasOfInterest?.first ?? placemark?.name
    }
}
