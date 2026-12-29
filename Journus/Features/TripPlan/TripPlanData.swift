import Foundation

struct TripPlanData {
    let tripID: UUID
    let onSelectDay: (CalendarDay?) -> Void
    let onAddPlace: () -> Void
    let onInvite: () -> Void
    let onOpenPhoto: (UUID) -> Void
}
