import Foundation

struct PlacePinData {
    let center: GeoPoint?
    let onAdd: (FoundPlace) -> Void
}
