import Combine

final class HomeViewModel {

    @Published private(set) var inviteStatus = "Bạn bè gửi link thì dán ở đây."

    private let dependency: Dependency<HomeData>
    private let router: HomeRouting

    init(dependency: Dependency<HomeData>, router: HomeRouting) {
        self.dependency = dependency
        self.router = router
    }

    // MARK: - Actions

    func pasteInvite(_ text: String?) {
        guard let text, let link = InviteLink(text: text) else {
            inviteStatus = "Đây không phải link mời"
            return
        }
        inviteStatus = "Bạn bè gửi link thì dán ở đây."
        router.openInvite(with: dependency.with(InviteData(link: link)))
    }

    func createTrip() {
        router.openNewTrip()
    }

    func openCamera() {
        router.openCamera()
    }

    func openRecap() {
        router.openRecap()
    }
}
