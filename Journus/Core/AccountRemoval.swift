import Foundation

extension Trip {

    static let removedMemberName = "Người đã rời"

    func heirs(of userID: String?) -> [Member] {
        guard let owner = member(of: userID), owner.role == .owner, owner.leftAt == nil else { return [] }
        return activeMembers.filter { $0.userID != nil && $0.id != owner.id }
    }

    mutating func removeAccount(of userID: String, heirID: UUID?) {
        for index in members.indices {
            if members[index].id == heirID {
                members[index].role = .owner
            } else if members[index].userID == userID {
                members[index].userID = nil
                members[index].displayName = Self.removedMemberName
                members[index].role = .member
                members[index].leftAt = members[index].leftAt ?? Date()
            }
        }
    }
}

// MARK: - AppServices

extension AppServices {

    func rename(to name: String) throws {
        guard let userID = session.user?.id else { return }
        for var trip in trips.trips where trip.member(of: userID) != nil {
            for index in trip.members.indices where trip.members[index].userID == userID {
                trip.members[index].displayName = name
            }
            try trips.save(trip)
        }
        session.user?.displayName = name
    }

    func deleteAccount(heirs: [UUID: UUID]) throws {
        guard let userID = session.user?.id else { return }
        for var trip in trips.trips {
            guard let member = trip.member(of: userID) else { continue }
            let candidates = trip.heirs(of: userID)
            if member.role == .owner, member.leftAt == nil, candidates.isEmpty {
                try exit(trip)
            } else {
                trip.removeAccount(of: userID, heirID: heirs[trip.id] ?? candidates.first?.id)
                try trips.save(trip)
            }
        }
        let looseIDs = Set(photos.loosePhotos(of: userID).map(\.id))
        removePhotos { $0.authorID == userID || looseIDs.contains($0.id) }
        reactions.remove(by: userID)
        notifications.reset()
        session.user = nil
    }
}
