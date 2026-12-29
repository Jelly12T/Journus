import Foundation

struct PlaceEditData {
    let place: Place
    let days: [CalendarDay]
    let onRemove: () -> Void
}
