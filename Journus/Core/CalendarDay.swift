import Foundation

struct CalendarDay: Codable, Hashable, Comparable {
    let year: Int
    let month: Int
    let day: Int

    init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    init?(_ components: DateComponents) {
        guard let year = components.year, let month = components.month, let day = components.day else { return nil }
        self.init(year: year, month: month, day: day)
    }

    init(date: Date, timeZone: TimeZone) {
        let parts = Calendar.gregorian(in: timeZone).dateComponents([.year, .month, .day], from: date)
        self.init(year: parts.year ?? 0, month: parts.month ?? 0, day: parts.day ?? 0)
    }

    func date(in timeZone: TimeZone) -> Date {
        let calendar = Calendar.gregorian(in: timeZone)
        return calendar.date(from: DateComponents(year: year, month: month, day: day)) ?? .distantPast
    }

    var shortText: String { "\(day)/\(month)" }
    var chipText: String { "\(weekdayText) \(day)" }

    var weekdayText: String {
        let weekday = Calendar.gregorian(in: .gmt).component(.weekday, from: date(in: .gmt))
        return weekday == 1 ? "CN" : "T\(weekday)"
    }

    var longText: String {
        let names = ["Chủ Nhật", "Thứ Hai", "Thứ Ba", "Thứ Tư", "Thứ Năm", "Thứ Sáu", "Thứ Bảy"]
        let weekday = Calendar.gregorian(in: .gmt).component(.weekday, from: date(in: .gmt))
        return "\(names[weekday - 1]) \(shortText)"
    }

    func adding(days: Int) -> CalendarDay {
        let date = Calendar.gregorian(in: .gmt).date(byAdding: .day, value: days, to: date(in: .gmt))
        return date.map { CalendarDay(date: $0, timeZone: .gmt) } ?? self
    }

    static func < (lhs: CalendarDay, rhs: CalendarDay) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }
}

// MARK: - TripDateRange

struct TripDateRange: Codable, Hashable {
    let start: CalendarDay
    let end: CalendarDay

    var text: String {
        "\(start.shortText) – \(end.shortText)"
    }

    var days: [CalendarDay] {
        Array(sequence(first: start) { day in day < end ? day.adding(days: 1) : nil })
    }

    func contains(_ day: CalendarDay) -> Bool {
        (start...end).contains(day)
    }

    var stampText: String {
        String(format: "%02d.%02d – %02d.%02d", start.day, start.month, end.day, end.month)
    }
}

// MARK: - Calendar

extension Calendar {
    static func gregorian(in timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }
}

// MARK: - Date

extension Date {
    func minuteOfDay(in timeZone: TimeZone) -> Int {
        let parts = Calendar.gregorian(in: timeZone).dateComponents([.hour, .minute], from: self)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }
}
