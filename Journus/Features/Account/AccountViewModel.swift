import Combine

final class AccountViewModel {

    @Published private(set) var name = ""

    private let dependency: Dependency<AccountData>
    private let router: AccountRouting

    private var services: AppServices { dependency.services }

    init(dependency: Dependency<AccountData>, router: AccountRouting) {
        self.dependency = dependency
        self.router = router
        name = dependency.services.session.user?.displayName ?? ""
    }

    // MARK: - Content

    var providerText: String { "Đăng nhập bằng \((services.session.user?.provider ?? .apple).title)" }
    var contactText: String { AppDefaults.contactEmail ?? "[email liên hệ]" }

    func isOn(_ topic: NotificationTopic) -> Bool {
        services.notifications.isOn(topic)
    }

    // MARK: - Edit

    func rename(to text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, text != name else {
            name = name
            return
        }
        do {
            try services.rename(to: text)
            name = text
        } catch {
            name = name
            router.showMessage("Chưa lưu được. Bạn thử lại nhé.")
        }
    }

    func set(_ topic: NotificationTopic, isOn: Bool) {
        services.notifications.set(topic, isOn: isOn)
    }

    // MARK: - Actions

    func close() {
        router.close()
    }

    func openLegal(_ document: LegalData.Document) {
        router.openLegal(with: dependency.with(LegalData(document: document)))
    }

    func contact() {
        guard let email = AppDefaults.contactEmail else { return router.showMessage("Chưa có email liên hệ.") }
        router.openMail(to: email)
    }

    func signOut() {
        services.session.user = nil
        openLogin()
    }

    func deleteAccount() {
        router.openAccountDelete(with: dependency.with(AccountDeleteData { [weak self] in self?.openLogin() }))
    }

    private func openLogin() {
        router.openLogin(with: dependency.with(LoginData(pendingInvite: nil)))
    }
}
