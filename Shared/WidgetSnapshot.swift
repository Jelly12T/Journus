import Foundation

// Những gì widget cần để tự vẽ mà không phải mở app
nonisolated struct WidgetSnapshot: Codable, Equatable {

    struct Shot: Codable, Equatable {
        let photoID: UUID
        let imageName: String
        let authorName: String
        let authorInitial: String
        let isMine: Bool
        let caption: String
        let placeName: String?
        let takenAt: Date
    }

    struct Trip: Codable, Equatable {
        let id: UUID
        let name: String
        let datesText: String
        // Trống khi chưa chốt ngày
        let start: Date?
        // Nửa đêm sau ngày cuối
        let end: Date?
        let coverName: String?
        let shot: Shot?
        // Số ảnh chụp trong ngày kết thúc lúc todayEnd
        let todayCount: Int
        let todayEnd: Date
    }

    enum Content: Equatable {
        case ongoing(Trip)
        // Không có chuyến đang đi thì hiện ảnh bìa chuyến gần nhất
        case cover(Trip)
        case empty
    }

    var trips: [Trip]
}

// MARK: - Content

nonisolated extension WidgetSnapshot {

    func content(at date: Date) -> Content {
        if let trip = trips.first(where: { $0.isOngoing(at: date) }) { return .ongoing(trip) }
        let finished = trips.filter { $0.isFinished(at: date) }.sorted { ($0.end ?? .distantPast) > ($1.end ?? .distantPast) }
        let others = trips.filter { !$0.isFinished(at: date) }.sorted { ($0.start ?? .distantFuture) < ($1.start ?? .distantFuture) }
        let nearest = finished + others
        return (nearest.first { $0.coverName != nil } ?? nearest.first).map(Content.cover) ?? .empty
    }

    // Những lúc chữ trên widget phải đổi trong 24 giờ tới
    func refreshDates(from now: Date) -> [Date] {
        let limit = now.addingTimeInterval(86_400)
        var dates = trips.flatMap { [$0.start, $0.end, $0.todayEnd] }.compactMap { $0 }
        if case .ongoing(let trip) = content(at: now), let takenAt = trip.shot?.takenAt {
            let minutes = Array(1...10) + Array(stride(from: 15, through: 55, by: 5))
            dates += minutes.map { takenAt.addingTimeInterval(Double($0) * 60) }
            dates += (1...24).map { takenAt.addingTimeInterval(Double($0) * 3_600) }
            let days = Int(limit.timeIntervalSince(takenAt) / 86_400)
            dates.append(takenAt.addingTimeInterval(Double(days) * 86_400))
        }
        return [now] + Set(dates).filter { $0 > now && $0 <= limit }.sorted()
    }
}

nonisolated extension WidgetSnapshot.Trip {

    func isOngoing(at date: Date) -> Bool {
        guard let start, let end else { return false }
        return start <= date && date < end
    }

    func isFinished(at date: Date) -> Bool {
        end.map { $0 <= date } ?? false
    }

    // Qua nửa đêm thì đếm lại từ 0
    func photoCount(at date: Date) -> Int {
        date < todayEnd ? todayCount : 0
    }
}

// MARK: - Texts

nonisolated extension WidgetSnapshot.Shot {

    // Ảnh của mình thì hiện tên nơi, ảnh của bạn thì hiện note
    func title(in trip: WidgetSnapshot.Trip) -> String {
        let note = caption.isEmpty ? nil : caption
        return (isMine ? placeName ?? note : note ?? placeName) ?? trip.name
    }

    func subtitle(at date: Date) -> String {
        if isMine, date.timeIntervalSince(takenAt) < 3_600 { return "Bạn vừa chụp" }
        return "\(authorName), \(Self.agoText(from: takenAt, to: date))"
    }

    static func agoText(from start: Date, to end: Date) -> String {
        let minutes = Int(end.timeIntervalSince(start) / 60)
        switch minutes {
        case ..<1: return "vừa xong"
        case ..<60: return "\(minutes) phút trước"
        case ..<1_440: return "\(minutes / 60) giờ trước"
        default: return "\(minutes / 1_440) ngày trước"
        }
    }
}
