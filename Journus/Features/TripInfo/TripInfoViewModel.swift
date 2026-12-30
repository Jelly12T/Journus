import Combine
import UIKit

final class TripInfoViewModel {

    struct MemberItem {
        let name: String
        let initial: String
        let note: String?
        let isMe: Bool
    }

    @Published private(set) var trip: Trip?

    private let dependency: Dependency<TripInfoData>
    private let router: TripInfoRouting
    private var cancellables = Set<AnyCancellable>()

    private var services: AppServices { dependency.services }
    private var userID: String? { services.session.user?.id }

    init(dependency: Dependency<TripInfoData>, router: TripInfoRouting) {
        self.dependency = dependency
        self.router = router
        let tripID = dependency.data.tripID
        services.trips.tripsPublisher
            .map { trips in trips.first { $0.id == tripID } }
            .sink { [weak self] in self?.trip = $0 }
            .store(in: &cancellables)
    }

    // MARK: - Content

    var cover: UIImage? { services.cover(ofTrip: dependency.data.tripID) }

    func isOwner(of trip: Trip) -> Bool { trip.exit(for: userID) == .delete }
    func exitTitle(for trip: Trip) -> String { trip.exit(for: userID).title }
    func sharesPhotos(in trip: Trip) -> Bool { trip.member(of: userID)?.sharesPhotos ?? true }

    func memberItems(for trip: Trip) -> [MemberItem] {
        trip.activeMembers.map { member in
            let isMe = member.userID != nil && member.userID == userID
            return MemberItem(
                name: isMe ? "Bạn" : member.displayName,
                initial: member.initial,
                note: member.userID == nil ? "đang chờ" : member.role == .owner ? "chủ chuyến" : nil,
                isMe: isMe
            )
        }
    }

    // MARK: - Edit

    func rename(to name: String) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let trip, !name.isEmpty, name != trip.name else {
            self.trip = trip
            return
        }
        update { $0.name = name }
    }

    func setSharesPhotos(_ isOn: Bool) {
        update { [userID] trip in
            for index in trip.members.indices where trip.members[index].userID == userID {
                trip.members[index].autoShare = isOn
            }
        }
    }

    func setViewLink(_ isOn: Bool) {
        update { $0.viewLinkToken = isOn ? UUID().uuidString.lowercased() : nil }
    }

    func pickDates() {
        guard let trip, isOwner(of: trip) else { return }
        let data = TripDatesData(dates: trip.dates) { [weak self] dates in
            self?.perform { try self?.services.changeDates(of: trip, to: dates) }
        }
        router.openDates(with: dependency.with(data))
    }

    private func update(_ change: (inout Trip) -> Void) {
        guard var trip else { return }
        change(&trip)
        perform { try services.trips.save(trip) }
    }

    private func perform(_ action: () throws -> Void) {
        do {
            try action()
        } catch {
            router.showMessage("Chưa lưu được. Bạn thử lại nhé.")
            trip = services.trips.trips.first { $0.id == dependency.data.tripID }
        }
    }

    // MARK: - Actions

    func close() {
        router.close()
    }

    func inviteFriends() {
        router.openInvite(with: dependency.with(InviteFriendsData(tripID: dependency.data.tripID, closeTitle: "Đóng")))
    }

    func shareViewLink() {
        router.showMessage("Link xem cần máy chủ nên chưa gửi được.")
    }

    func exitTrip() {
        guard let trip else { return }
        router.openExitTrip(with: dependency.with(ExitTripData(trip: trip) { [weak self] in self?.router.closeTrip() }))
    }
}
