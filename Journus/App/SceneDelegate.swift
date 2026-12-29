import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }

        let services = AppServices(auth: AuthService(), session: SessionStore())
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = UINavigationController(rootViewController: firstScreen(services: services))
        window.makeKeyAndVisible()
        self.window = window
    }

    // MARK: - First screen

    private func firstScreen(services: AppServices) -> UIViewController {
        if let user = services.session.user {
            return HomeRouter.build(with: Dependency(services: services, data: HomeData(user: user)))
        }
        return LoginRouter.build(with: Dependency(services: services, data: LoginData()))
    }
}
