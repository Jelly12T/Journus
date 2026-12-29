import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    private let services = AppServices(
        auth: SceneDelegate.makeAuthService(),
        session: SessionStore(),
        invite: MockInviteService(),
        onboarding: OnboardingService()
    )
    private let navigationController = UINavigationController()

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }

        navigationController.setNavigationBarHidden(true, animated: false)
        showRoot(invite: inviteLink(in: connectionOptions.urlContexts))

        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = navigationController
        window.makeKeyAndVisible()
        self.window = window
    }

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        guard let invite = inviteLink(in: URLContexts) else { return }
        navigationController.dismiss(animated: false)
        showRoot(invite: invite)
    }

    // MARK: - Services

    private static func makeAuthService() -> AuthServicing {
        #if DEV
        DevAuthService()
        #else
        AuthService()
        #endif
    }

    // MARK: - Root

    private func showRoot(invite: InviteLink?) {
        let screens: [UIViewController]
        if let user = services.session.user {
            screens = HomeRouter.stack(with: Dependency(services: services, data: HomeData(user: user)), invite: invite)
        } else {
            screens = [LoginRouter.build(with: Dependency(services: services, data: LoginData(pendingInvite: invite)))]
        }
        navigationController.setViewControllers(screens, animated: false)
    }

    private func inviteLink(in contexts: Set<UIOpenURLContext>) -> InviteLink? {
        contexts.lazy.compactMap { InviteLink(url: $0.url) }.first
    }
}
