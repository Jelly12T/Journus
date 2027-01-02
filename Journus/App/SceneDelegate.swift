import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    private let services = SceneDelegate.makeServices()
    private lazy var widget = WidgetUpdater(
        session: services.session,
        trips: services.trips,
        places: services.places,
        photos: services.photos
    )
    private lazy var uploader = MockPhotoUploader(photos: services.photos)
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
        widget.start()
        uploader.start()
        appLink(in: connectionOptions.urlContexts).map(open)
    }

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        if let link = appLink(in: URLContexts) { return open(link) }
        guard let invite = inviteLink(in: URLContexts) else { return }
        navigationController.dismiss(animated: false)
        showRoot(invite: invite)
    }

    // Người dùng vừa đăng nhập hoặc đã sang ngày mới thì widget cũng phải đổi
    func sceneDidEnterBackground(_ scene: UIScene) {
        widget.update()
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
            onboarding: OnboardingService(),
            notifications: NotificationSettingsStore()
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

    // MARK: - Links

    private func open(_ link: AppLink) {
        switch link {
        case .camera:
            openCamera()
        case .trip(let tripID, let photoID):
            guard let user = services.session.user,
                  services.trips.trips.contains(where: { $0.id == tripID && $0.isVisible(to: user.id) }) else { return }
            closeSheets()
            let data = TripData(tripID: tripID, focusPhotoID: photoID)
            TripRouter.show(with: Dependency(services: services, data: data), in: navigationController, animated: false)
        }
    }

    // Chưa đăng nhập vẫn chụp được
    private func openCamera() {
        guard !CameraRouter.isWaitingToCapture(in: navigationController) else { return }
        closeSheets()
        let camera = CameraRouter.build(with: Dependency(services: services, data: CameraData(tripID: nil)))
        navigationController.present(camera, animated: false)
    }

    // Ảnh vừa chụp mà chưa bấm Gửi thì gửi luôn, như lúc rời app
    private func closeSheets() {
        services.capture.sendDrafts()
        navigationController.dismiss(animated: false)
    }

    private func appLink(in contexts: Set<UIOpenURLContext>) -> AppLink? {
        contexts.lazy.compactMap { AppLink(url: $0.url) }.first
    }

    private func inviteLink(in contexts: Set<UIOpenURLContext>) -> InviteLink? {
        contexts.lazy.compactMap { InviteLink(url: $0.url) }.first
    }
}
