import Foundation

struct TripSchedule {
    let startDate: Date
    let endDate: Date
    let timeZone: TimeZone

    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }
}

// MARK: - TripPhase

enum TripPhase: Equatable {
    case idea
    case upcoming(daysLeft: Int)
    case ongoing(day: Int, total: Int)
    case finished

    init(schedule: TripSchedule?, now: Date = Date()) {
        guard let schedule else {
            self = .idea
            return
        }
        let calendar = schedule.calendar
        let today = calendar.startOfDay(for: now)
        let start = calendar.startOfDay(for: schedule.startDate)
        let end = calendar.startOfDay(for: schedule.endDate)
        func days(from: Date, to: Date) -> Int {
            calendar.dateComponents([.day], from: from, to: to).day ?? 0
        }

        if today < start {
            self = .upcoming(daysLeft: days(from: today, to: start))
        } else if today <= end {
            self = .ongoing(day: days(from: start, to: today) + 1, total: days(from: start, to: end) + 1)
        } else {
            self = .finished
        }
    }
}
