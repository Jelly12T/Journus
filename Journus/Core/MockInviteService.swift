import UIKit

final class MockInviteService: InviteServicing {

    private struct Sample {
        let tripName: String
        let coverPhotoID: String
        let startOffset: Int
        let endOffset: Int
    }

    private let session: SessionStoring
    private let trips: TripStoring
    private let timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh") ?? .current
    private let memberNames = ["Lâm", "Minh", "Hà"]

    init(session: SessionStoring, trips: TripStoring) {
        self.session = session
        self.trips = trips
    }

    // MARK: - InviteServicing

    func preview(of link: InviteLink) async throws -> InvitePreview {
        try await wait()
        guard link.token != "expired" else { throw InviteError.expired }
        let sample = sample(for: link)
        return InvitePreview(
            tripName: sample.tripName,
            dates: dates(for: link),
            timeZone: timeZone,
            cover: UIImage(named: sample.coverPhotoID),
            inviterName: memberNames[1],
            memberInitials: memberNames.map { String($0.prefix(1)) },
            joinedTripID: joinedTrip(for: link).flatMap { $0.isVisible(to: session.user?.id) ? $0.id : nil }
        )
    }

    func unclaimedNames(of link: InviteLink) async throws -> [UnclaimedName] {
        try await wait()
        let tuan = UnclaimedName(id: "tuan", name: "Tuấn")
        let lan = UnclaimedName(id: "lan", name: "Lan")
        switch link.token {
        case "noname": return []
        case "names": return [tuan, lan]
        default: return [tuan]
        }
    }

    func join(_ link: InviteLink, claiming nameID: String?, displayName: String) async throws -> UUID {
        try await wait()
        if var trip = joinedTrip(for: link) {
            if let index = trip.members.firstIndex(where: { $0.userID == session.user?.id }) {
                trip.members[index].leftAt = nil
            } else {
                trip.members.append(Member(userID: session.user?.id, displayName: displayName))
            }
            try trips.save(trip)
            return trip.id
        }
        let sample = sample(for: link)
        var members = memberNames.enumerated().map { index, name in
            Member(userID: "mock-\(index)", displayName: name, role: index == 0 ? .owner : .member)
        }
        members.append(Member(userID: session.user?.id, displayName: displayName))
        let trip = Trip(
            name: sample.tripName,
            dates: dates(for: link),
            timeZone: timeZone,
            coverPhotoID: sample.coverPhotoID,
            members: members,
            invite: Invite(token: link.token)
        )
        try trips.save(trip)
        return trip.id
    }

    // MARK: - Samples

    private func joinedTrip(for link: InviteLink) -> Trip? {
        trips.trips.first { $0.invite.token == link.token }
    }

    private func sample(for link: InviteLink) -> Sample {
        switch link.token {
        case "phuquoc":
            Sample(tripName: "Phú Quốc", coverPhotoID: "SampleBeach", startOffset: -60, endOffset: -57)
        case "ninhbinh":
            Sample(tripName: "Ninh Bình", coverPhotoID: "LoginLake", startOffset: -115, endOffset: -113)
        default:
            Sample(tripName: "Đà Lạt cuối năm", coverPhotoID: "SampleCover", startOffset: -1, endOffset: 2)
        }
    }

    private func dates(for link: InviteLink) -> TripDateRange? {
        guard link.token != "nodate" else { return nil }
        let sample = sample(for: link)
        return TripDateRange(start: day(offset: sample.startOffset), end: day(offset: sample.endOffset))
    }

    private func day(offset: Int) -> CalendarDay {
        let date = Calendar.gregorian(in: timeZone).date(byAdding: .day, value: offset, to: Date()) ?? Date()
        return CalendarDay(date: date, timeZone: timeZone)
    }

    private func wait() async throws {
        try await Task.sleep(for: .milliseconds(400))
    }
}
