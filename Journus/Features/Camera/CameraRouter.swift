import UIKit

protocol CameraRouting: AnyObject {
    func close()
    func openDone(with dependency: Dependency<CameraDoneData>)
    func openImport(with dependency: Dependency<ImportPhotosData>)
    func openTrip(with dependency: Dependency<TripData>)
    func openSettings()
}

final class CameraRouter: CameraRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<CameraData>) -> UIViewController {
        let router = CameraRouter()
        let viewModel = CameraViewModel(dependency: dependency, router: router)
        let viewController = CameraViewController(viewModel: viewModel)
        router.viewController = viewController

        let navigationController = CameraNavigationController(rootViewController: viewController)
        navigationController.setNavigationBarHidden(true, animated: false)
        navigationController.modalPresentationStyle = .fullScreen
        return navigationController
    }

    static func isWaitingToCapture(in host: UINavigationController) -> Bool {
        guard let camera = host.presentedViewController as? CameraNavigationController else { return false }
        return camera.viewControllers.count == 1 && camera.presentedViewController == nil
    }

    // MARK: - Navigation

    func close() {
        viewController?.navigationController?.presentingViewController?.dismiss(animated: true)
    }

    func openDone(with dependency: Dependency<CameraDoneData>) {
        viewController?.navigationController?.pushViewController(CameraDoneRouter.build(with: dependency), animated: false)
    }

    func openImport(with dependency: Dependency<ImportPhotosData>) {
        viewController?.present(ImportPhotosRouter.build(with: dependency), animated: true)
    }

    func openTrip(with dependency: Dependency<TripData>) {
        guard let host = viewController?.navigationController?.presentingViewController as? UINavigationController else { return }
        TripRouter.show(with: dependency, in: host, animated: false)
        host.dismiss(animated: true)
    }

    func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

// MARK: - CameraNavigationController

private final class CameraNavigationController: UINavigationController {
    override var childForStatusBarStyle: UIViewController? { topViewController }
}
