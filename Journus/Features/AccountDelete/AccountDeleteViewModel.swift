import Combine
import Foundation

final class AccountDeleteViewModel {

    struct Handover {
        let tripID: UUID
        let title: String
        let heirs: [Member]
    }

    let handovers: [Handover]
    @Published private(set) var heirIDs: [UUID: UUID]

    private let dependency: Dependency<AccountDeleteData>
    private let router: AccountDeleteRouting

    init(dependency: Dependency<AccountDeleteData>, router: AccountDeleteRouting) {
        self.dependency = dependency
        self.router = router
        let userID = dependency.services.session.user?.id
        handovers = TripSorter.sorted(dependency.services.trips.trips).compactMap { trip in
            let heirs = trip.heirs(of: userID)
            return heirs.isEmpty ? nil : Handover(tripID: trip.id, title: "Giao \(trip.name) cho", heirs: heirs)
        }
        heirIDs = Dictionary(uniqueKeysWithValues: handovers.compactMap { handover in
            handover.heirs.first.map { (handover.tripID, $0.id) }
        })
    }

    // MARK: - Actions

    func pick(_ heir: Member, for handover: Handover) {
        heirIDs[handover.tripID] = heir.id
    }

    func delete() {
        do {
            try dependency.services.deleteAccount(heirs: heirIDs)
            router.close(completion: dependency.data.onDelete)
        } catch {
            router.showMessage("Chưa xoá được. Bạn thử lại nhé.")
        }
    }

    func cancel() {
        router.close {}
    }
}
