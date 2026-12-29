import UIKit

struct InvitePreview {
    let tripName: String
    let schedule: TripSchedule?
    let cover: UIImage?
    let inviterName: String
    let inviterIndex: Int
    let memberInitials: [String]
    let isMember: Bool
}

struct UnclaimedName {
    let id: String
    let name: String
}

enum InviteError: Error {
    case expired
    case nameTaken
}

protocol InviteServicing: AnyObject {
    func preview(of link: InviteLink) async throws -> InvitePreview
    func unclaimedNames(of link: InviteLink) async throws -> [UnclaimedName]
    func join(_ link: InviteLink, claiming nameID: String?, displayName: String) async throws
}
