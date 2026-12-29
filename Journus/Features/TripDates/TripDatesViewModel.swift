import Combine
import Foundation

final class TripDatesViewModel {

    @Published private(set) var start: CalendarDay?
    @Published private(set) var end: CalendarDay?

    private let dependency: Dependency<TripDatesData>
    private let router: TripDatesRouting

    init(dependency: Dependency<TripDatesData>, router: TripDatesRouting) {
        self.dependency = dependency
        self.router = router
        start = dependency.data.dates?.start
        end = dependency.data.dates?.end
    }

    // MARK: - Selection

    var range: TripDateRange? {
        start.map { TripDateRange(start: $0, end: end ?? $0) }
    }

    var selectedDays: [CalendarDay] {
        guard let range else { return [] }
        let calendar = Calendar.gregorian(in: .gmt)
        let last = range.end.date(in: .gmt)
        var date = range.start.date(in: .gmt)
        var days: [CalendarDay] = []
        while date <= last {
            days.append(CalendarDay(date: date, timeZone: .gmt))
            guard let next = calendar.date(byAdding: .day, value: 1, to: date) else { break }
            date = next
        }
        return days
    }

    func pick(_ day: CalendarDay) {
        if let start, end == nil, start <= day {
            end = day
        } else {
            end = nil
            start = day
        }
    }

    // MARK: - Actions

    func done() {
        finish(with: range)
    }

    func clear() {
        finish(with: nil)
    }

    private func finish(with range: TripDateRange?) {
        dependency.data.onPick(range)
        router.close()
    }
}
