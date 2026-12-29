import Foundation

enum TripPhase: Equatable {
    case idea
    case upcoming(daysLeft: Int)
    case ongoing(day: Int, total: Int)
    case finished

    init(dates: TripDateRange?, timeZone: TimeZone, now: Date = Date()) {
        guard let dates else {
            self = .idea
            return
        }
        let calendar = Calendar.gregorian(in: timeZone)
        let today = calendar.startOfDay(for: now)
        let start = dates.start.date(in: timeZone)
        let end = dates.end.date(in: timeZone)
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

    var isOngoing: Bool {
        if case .ongoing = self { return true }
        return false
    }

    // MARK: - Texts

    var title: String {
        switch self {
        case .idea: "Chưa chốt ngày"
        case .upcoming(let daysLeft): "\(daysLeft) ngày nữa"
        case .ongoing(let day, let total): "Ngày \(day) trên \(total)"
        case .finished: "Đã về"
        }
    }
}
