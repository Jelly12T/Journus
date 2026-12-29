import Foundation

struct TripPlanData {
    let tripID: UUID
    let onAddPlace: () -> Void
    let onInvite: () -> Void
}
