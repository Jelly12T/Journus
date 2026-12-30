import Foundation

struct Trip: Codable, Identifiable {
    let id: UUID
    var name: String
    var dates: TripDateRange?
    var timeZoneID: String
    var coverPhotoID: String?
    var members: [Member]
    var invite: Invite
    var viewLinkToken: String?
    let createdAt: Date
    var updatedAt: Date
    var deletedAt: Date?

    init(
        name: String,
        dates: TripDateRange?,
        timeZone: TimeZone = .current,
        coverPhotoID: String? = nil,
        members: [Member],
        invite: Invite = Invite()
    ) {
        id = UUID()
        self.name = name
        self.dates = dates
        timeZoneID = timeZone.identifier
        self.coverPhotoID = coverPhotoID
        self.members = members
        self.invite = invite
        createdAt = Date()
        updatedAt = createdAt
    }

    var timeZone: TimeZone { TimeZone(identifier: timeZoneID) ?? .current }

    func name(of authorID: String?, for userID: String?) -> String {
        guard authorID != userID else { return "Bạn" }
        return members.first { $0.userID == authorID }?.displayName ?? "Ai đó"
    }

    func name(ofMember memberID: UUID, for userID: String?) -> String {
        guard let member = members.first(where: { $0.id == memberID }) else { return "Ai đó" }
        return member.userID != nil && member.userID == userID ? "Bạn" : member.displayName
    }

    var isViewLinkOn: Bool { viewLinkToken != nil }

    func phase(now: Date = Date()) -> TripPhase {
        TripPhase(dates: dates, timeZone: timeZone, now: now)
    }
}

// MARK: - Member

struct Member: Codable, Identifiable {

    enum Role: String, Codable {
        case owner
        case member
    }

    let id: UUID
    var userID: String?
    var displayName: String
    var role: Role
    var leftAt: Date?
    var autoShare: Bool?

    init(userID: String?, displayName: String, role: Role = .member) {
        id = UUID()
        self.userID = userID
        self.displayName = displayName
        self.role = role
    }

    var sharesPhotos: Bool { autoShare ?? true }
    var initial: String { displayName.prefix(1).uppercased() }
}

// MARK: - Invite

struct Invite: Codable {
    let token: String
    let expiresAt: Date

    init(token: String = UUID().uuidString.lowercased(), expiresAt: Date = Date(timeIntervalSinceNow: AppDefaults.inviteLifetime)) {
        self.token = token
        self.expiresAt = expiresAt
    }

    var isExpired: Bool { expiresAt <= Date() }
}
