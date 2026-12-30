import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    private let services = SceneDelegate.makeServices()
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

    private static func makeServices() -> AppServices {
        let session = SessionStore()
        let trips = TripStore()
        let places = PlaceStore()
        let photos = PhotoService(session: session)
        return AppServices(
            auth: makeAuthService(),
            session: session,
            trips: trips,
            places: places,
            photos: photos,
            reactions: ReactionStore(),
            expenses: ExpenseStore(),
            importer: PhotoImporter(),
            placeSearch: ApplePlaceSearch(),
            routes: AppleRouteFinder(),
            location: LocationService(),
            capture: CaptureService(
                session: session,
                trips: trips,
                places: places,
                photos: photos,
                namer: PlaceNamer()
            ),
            invite: MockInviteService(session: session, trips: trips),
            onboarding: OnboardingService()
        )
    }

    private static func makeAuthService() -> AuthServicing {
        #if DEV
        DevAuthService()
        #else
        AuthService()
        #endif
    }

    // MARK: - Root

    private func showRoot(invite: InviteLink?) {
        services.capture.sendDrafts()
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
