import Foundation

enum TripSorter {

    static func sorted(_ trips: [Trip], now: Date = Date()) -> [Trip] {
        trips.sorted { lhs, rhs in
            let left = rank(lhs.phase(now: now))
            let right = rank(rhs.phase(now: now))
            guard left == right else { return left < right }
            guard let leftStart = lhs.dates?.start, let rightStart = rhs.dates?.start, leftStart != rightStart else {
                return lhs.createdAt > rhs.createdAt
            }
            if case .upcoming = lhs.phase(now: now) {
                return leftStart < rightStart
            }
            return rightStart < leftStart
        }
    }

    static func featuredFirst(_ trips: [Trip], now: Date = Date()) -> [Trip] {
        let sorted = sorted(trips, now: now)
        guard let first = sorted.first, case .idea = first.phase(now: now),
              let index = sorted.firstIndex(where: { $0.phase(now: now) == .finished }) else { return sorted }
        return [sorted[index]] + sorted[..<index] + sorted[(index + 1)...]
    }

    private static func rank(_ phase: TripPhase) -> Int {
        switch phase {
        case .ongoing: 0
        case .upcoming: 1
        case .idea: 2
        case .finished: 3
        }
    }
}
