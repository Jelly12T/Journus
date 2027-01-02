import Foundation

struct TripPickData {
    let trips: [Trip]
    let onPick: (Trip) -> Void
    let onCreate: () -> Void
}
