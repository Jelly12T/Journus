import Combine

final class LoginViewModel {

    @Published private(set) var loadingProvider: AuthProvider?
    @Published private(set) var errorMessage: String?

    private let dependency: Dependency<LoginData>
    private let router: LoginRouting

    init(dependency: Dependency<LoginData>, router: LoginRouting) {
        self.dependency = dependency
        self.router = router
    }

    // MARK: - Legal

    func openLegal(_ document: LegalData.Document) {
        router.openLegal(with: dependency.with(LegalData(document: document)))
    }

    // MARK: - Sign in

    func signIn(with provider: AuthProvider) {
        guard loadingProvider == nil else { return }
        loadingProvider = provider
        errorMessage = nil

        Task {
            defer { loadingProvider = nil }
            do {
                let services = dependency.services
                var user = try await services.auth.signIn(with: provider)
                let knownName = services.trips.trips.lazy.compactMap { $0.member(of: user.id)?.displayName }.first
                user.displayName = knownName ?? user.displayName
                services.session.user = user
                router.openHome(with: dependency.with(HomeData(user: user)), invite: dependency.data.pendingInvite)
            } catch AuthError.cancelled {
            } catch AuthError.notConfigured {
                errorMessage = "Đăng nhập bằng Google chưa dùng được. Bạn dùng Apple nhé."
            } catch {
                errorMessage = "Chưa đăng nhập được. Bạn thử lại nhé."
            }
        }
    }
}
