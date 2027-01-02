import Foundation

enum TripExit {
    case delete
    case leave

    var title: String {
        switch self {
        case .delete: "Xoá chuyến"
        case .leave: "Rời chuyến"
        }
    }
}

// MARK: - Trip

extension Trip {

    var activeMembers: [Member] { members.filter { $0.leftAt == nil } }

    func isVisible(to userID: String?) -> Bool {
        guard let member = member(of: userID) else { return false }
        return member.leftAt == nil
    }

    func exit(for userID: String?) -> TripExit {
        guard let member = member(of: userID) else { return .delete }
        return member.role == .owner ? .delete : .leave
    }

    func member(of userID: String?) -> Member? {
        guard let userID else { return nil }
        return members.first { $0.userID == userID }
    }
}

// MARK: - TripStoring

extension TripStoring {
    func exit(_ trip: Trip, userID: String?) throws {
        var updated = trip
        switch trip.exit(for: userID) {
        case .delete:
            updated.deletedAt = Date()
        case .leave:
            guard let index = updated.members.firstIndex(where: { $0.userID == userID }) else { return }
            updated.members[index].leftAt = Date()
        }
        try save(updated)
    }
}
