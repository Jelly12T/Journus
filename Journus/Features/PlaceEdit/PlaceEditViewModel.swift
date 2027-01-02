import Combine
import Foundation

final class PlaceEditViewModel {

    @Published private(set) var day: CalendarDay?
    @Published private(set) var minute: Int?

    var name: String
    var tip: String
    var isStay: Bool
    let days: [CalendarDay]

    private let dependency: Dependency<PlaceEditData>
    private let router: PlaceEditRouting
    // 9 giờ sáng
    private let defaultMinute = 9 * 60
    // 23:45
    private let lastMinute = 24 * 60 - AppDefaults.minuteStep

    init(dependency: Dependency<PlaceEditData>, router: PlaceEditRouting) {
        self.dependency = dependency
        self.router = router
        let place = dependency.data.place
        name = place.name
        tip = place.tip ?? ""
        isStay = place.isStay
        day = place.day
        minute = place.minuteOfDay
        days = dependency.data.days
    }

    // MARK: - Edit

    func pick(_ day: CalendarDay?) {
        self.day = day
    }

    func changeTime(isLater: Bool) {
        guard let minute else {
            self.minute = defaultMinute
            return
        }
        self.minute = min(max(minute + (isLater ? 1 : -1) * AppDefaults.minuteStep, 0), lastMinute)
    }

    // MARK: - Finish

    func done() {
        let places = dependency.services.places
        guard var place = places.all.first(where: { $0.id == dependency.data.place.id }) else { return router.close {} }
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let tip = tip.trimmingCharacters(in: .whitespacesAndNewlines)
        if !name.isEmpty, name != place.name {
            place.name = name
            place.needsName = false
        }
        if day != place.day {
            place.order = places.nextOrder(in: place.tripID, day: day)
            place.day = day
        }
        place.minuteOfDay = minute
        place.tip = tip.isEmpty ? nil : tip
        place.isStay = isStay
        do {
            try places.save(place)
            router.close {}
        } catch {
            router.showMessage("Chưa lưu được. Bạn thử lại nhé.")
        }
    }

    func remove() {
        router.close(completion: dependency.data.onRemove)
    }
}
