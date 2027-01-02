import UIKit

protocol HomeRouting: AnyObject {
    func openInvite(with dependency: Dependency<InviteData>)
    func openNewTrip(with dependency: Dependency<TripNewData>)
    func openTrip(with dependency: Dependency<TripData>)
    func openExitTrip(with dependency: Dependency<ExitTripData>)
    func openCamera(with dependency: Dependency<CameraData>)
    func openLoosePhotos(with dependency: Dependency<LoosePhotosData>)
    func openAccount(with dependency: Dependency<AccountData>)
}

final class HomeRouter: HomeRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<HomeData>) -> UIViewController {
        let router = HomeRouter()
        let viewModel = HomeViewModel(dependency: dependency, router: router)
        let viewController = HomeViewController(viewModel: viewModel)
        router.viewController = viewController
        return viewController
    }

    static func stack(with dependency: Dependency<HomeData>, invite: InviteLink?) -> [UIViewController] {
        let home = build(with: dependency)
        if let invite {
            return [home, InviteRouter.build(with: dependency.with(InviteData(link: invite)))]
        }
        let services = dependency.services
        guard let trip = services.capture.target(at: services.location.point, openedIn: nil).trip else { return [home] }
        return [home, TripRouter.build(with: dependency.with(TripData(tripID: trip.id)))]
    }

    // MARK: - Navigation

    func openInvite(with dependency: Dependency<InviteData>) {
        push(InviteRouter.build(with: dependency))
    }

    func openNewTrip(with dependency: Dependency<TripNewData>) {
        push(TripNewRouter.build(with: dependency))
    }

    func openTrip(with dependency: Dependency<TripData>) {
        push(TripRouter.build(with: dependency))
    }

    func openExitTrip(with dependency: Dependency<ExitTripData>) {
        guard let viewController else { return }
        viewController.present(ExitTripRouter.build(with: dependency, width: viewController.view.bounds.width), animated: true)
    }

    func openCamera(with dependency: Dependency<CameraData>) {
        viewController?.present(CameraRouter.build(with: dependency), animated: true)
    }

    func openLoosePhotos(with dependency: Dependency<LoosePhotosData>) {
        push(LoosePhotosRouter.build(with: dependency))
    }

    func openAccount(with dependency: Dependency<AccountData>) {
        push(AccountRouter.build(with: dependency))
    }

    private func push(_ screen: UIViewController) {
        viewController?.navigationController?.pushViewController(screen, animated: true)
    }
}
