import Combine
import Foundation

final class InviteViewModel {

    @Published private(set) var preview: InvitePreview?
    @Published private(set) var isJoining = false

    private let dependency: Dependency<InviteData>
    private let router: InviteRouting

    init(dependency: Dependency<InviteData>, router: InviteRouting) {
        self.dependency = dependency
        self.router = router
    }

    // MARK: - Load

    func load() {
        Task {
            do {
                let preview = try await dependency.services.invite.preview(of: dependency.data.link)
                if let tripID = preview.joinedTripID {
                    openTrip(tripID)
                } else {
                    self.preview = preview
                }
            } catch {
                router.showErrorAndClose(message(for: error))
            }
        }
    }

    func close() {
        router.close()
    }

    // MARK: - Join

    func join() {
        guard preview != nil, !isJoining else { return }
        isJoining = true
        Task {
            defer { isJoining = false }
            do {
                let names = try await dependency.services.invite.unclaimedNames(of: dependency.data.link)
                if names.isEmpty {
                    try await join(claiming: nil)
                } else {
                    let data = ClaimNameData(names: names) { [weak self] name in
                        self?.didPick(name)
                    }
                    router.openClaimName(with: dependency.with(data))
                }
            } catch {
                router.showError(message(for: error))
            }
        }
    }

    private func didPick(_ name: UnclaimedName?) {
        isJoining = true
        Task {
            defer { isJoining = false }
            do {
                try await join(claiming: name)
            } catch InviteError.nameTaken {
                do {
                    try await join(claiming: nil)
                } catch {
                    router.showError(message(for: error))
                }
            } catch {
                router.showError(message(for: error))
            }
        }
    }

    private func join(claiming name: UnclaimedName?) async throws {
        guard let displayName = await displayName(claiming: name) else { return }
        let services = dependency.services
        let tripID = try await services.invite.join(dependency.data.link, claiming: name?.id, displayName: displayName)

        await services.onboarding.requestNotifications()
        if await services.onboarding.shouldShowWidgetHint() {
            router.openWidgetHint(with: dependency.with(WidgetHintData(tripID: tripID)))
        } else {
            openTrip(tripID)
        }
    }

    private func openTrip(_ tripID: UUID) {
        router.openTrip(with: dependency.with(TripData(tripID: tripID)))
    }

    private func displayName(claiming name: UnclaimedName?) async -> String? {
        let session = dependency.services.session
        let saved = session.user?.displayName
        var picked = name?.name ?? saved
        if picked == nil {
            picked = await router.askDisplayName()
        }
        if saved == nil, let picked, let user = session.user {
            session.user = User(id: user.id, displayName: picked)
        }
        return picked
    }

    private func message(for error: Error) -> String {
        if case InviteError.expired = error {
            return "Link này hết hạn. Bạn nhờ người trong nhóm gửi link mới nhé."
        }
        return "Chưa mở được lời mời. Bạn thử lại nhé."
    }
}
