import Foundation

final class InviteFriendsViewModel {

    private let dependency: Dependency<InviteFriendsData>
    private let router: InviteFriendsRouting

    init(dependency: Dependency<InviteFriendsData>, router: InviteFriendsRouting) {
        self.dependency = dependency
        self.router = router
    }

    private var trip: Trip? {
        dependency.services.trips.trips.first { $0.id == dependency.data.tripID }
    }

    var closeTitle: String { dependency.data.closeTitle }
    var inviteText: String? { trip.map { InviteLink(token: $0.invite.token).text } }

    // MARK: - Actions

    func renewInviteIfNeeded() {
        guard var trip, trip.invite.isExpired else { return }
        trip.invite = Invite()
        do {
            try dependency.services.trips.save(trip)
        } catch {
            router.showError("Chưa tạo được link mới. Bạn thử lại nhé.")
        }
    }

    func share() {
        renewInviteIfNeeded()
        guard let trip, !trip.invite.isExpired, let inviteText else { return }
        router.share("Vào chuyến \(trip.name) với mình nhé!\n\(inviteText)") { [onboarding = dependency.services.onboarding] in
            Task { await onboarding.requestNotifications() }
        }
    }

    func close() {
        router.close()
    }
}
