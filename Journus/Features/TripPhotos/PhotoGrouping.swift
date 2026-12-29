import Foundation

struct PhotoSection {
    let title: String
    let photos: [Photo]

    var newest: Date { photos.map(\.takenAt).max() ?? .distantPast }

    var rows: [Int] {
        var left = photos.count - 1
        var rows: [Int] = []
        while left > 0 {
            let count = left == 1 ? 1 : left == 2 || left == 4 ? 2 : 3
            rows.append(count)
            left -= count
        }
        return rows
    }
}

// MARK: - PhotoGrouping

enum PhotoGrouping {

    private enum Key: Hashable {
        case place(UUID)
        case before
        case after
        case unknown
    }

    static func sections(of photos: [Photo], places: [Place], trip: Trip, likes: [UUID: Int] = [:]) -> [PhotoSection] {
        let names = Dictionary(places.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        let groups = Dictionary(grouping: photos) { photo -> Key in
            if let placeID = photo.placeID, names[placeID] != nil { return .place(placeID) }
            let day = CalendarDay(date: photo.takenAt, timeZone: trip.timeZone)
            guard let dates = trip.dates else { return .before }
            return day < dates.start ? .before : dates.end < day ? .after : .unknown
        }
        return groups
            .map { key, photos in
                PhotoSection(title: title(of: key, names: names), photos: heroFirst(photos, likes: likes))
            }
            .sorted { $0.newest > $1.newest }
    }

    private static func heroFirst(_ photos: [Photo], likes: [UUID: Int]) -> [Photo] {
        var sorted = photos.sorted { $0.takenAt > $1.takenAt }
        let most = sorted.map { likes[$0.id] ?? 0 }.max() ?? 0
        guard most > 0, let index = sorted.firstIndex(where: { likes[$0.id] == most }) else { return sorted }
        sorted.insert(sorted.remove(at: index), at: 0)
        return sorted
    }

    private static func title(of key: Key, names: [UUID: String]) -> String {
        switch key {
        case .place(let id): names[id] ?? ""
        case .before: "Trước chuyến đi"
        case .after: "Sau chuyến đi"
        case .unknown: "Chưa rõ nơi"
        }
    }
}
