import UIKit

final class MockInviteService: InviteServicing {

    func preview(of link: InviteLink) async throws -> InvitePreview {
        try await wait()
        guard link.token != "expired" else { throw InviteError.expired }

        let timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh") ?? .current
        let day: TimeInterval = 86_400
        let schedule = TripSchedule(
            startDate: Date(timeIntervalSinceNow: -day),
            endDate: Date(timeIntervalSinceNow: 2 * day),
            timeZone: timeZone
        )
        return InvitePreview(
            tripName: "Đà Lạt cuối năm",
            schedule: link.token == "nodate" ? nil : schedule,
            cover: .sampleCover,
            inviterName: "Minh",
            inviterIndex: 1,
            memberInitials: ["L", "M", "H"],
            isMember: false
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

    func join(_ link: InviteLink, claiming nameID: String?, displayName: String) async throws {
        try await wait()
    }

    private func wait() async throws {
        try await Task.sleep(for: .milliseconds(400))
    }
}
