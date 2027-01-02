import UIKit

protocol LoosePhotosRouting: AnyObject {
    func close()
    func openTripPick(with dependency: Dependency<TripPickData>)
    func openNewTrip(with dependency: Dependency<TripNewData>)
    func showMessage(_ message: String)
}

final class LoosePhotosRouter: LoosePhotosRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<LoosePhotosData>) -> UIViewController {
        let router = LoosePhotosRouter()
        let viewModel = LoosePhotosViewModel(dependency: dependency, router: router)
        let viewController = LoosePhotosViewController(viewModel: viewModel)
        router.viewController = viewController
        return viewController
    }

    // MARK: - Navigation

    func close() {
        viewController?.navigationController?.popViewController(animated: true)
    }

    func openTripPick(with dependency: Dependency<TripPickData>) {
        guard let viewController else { return }
        let sheet = TripPickRouter.build(with: dependency, width: viewController.view.bounds.width)
        viewController.present(sheet, animated: true)
    }

    func openNewTrip(with dependency: Dependency<TripNewData>) {
        viewController?.navigationController?.pushViewController(TripNewRouter.build(with: dependency), animated: true)
    }

    func showMessage(_ message: String) {
        viewController?.showMessage(message)
    }
}
