import UIKit

protocol PlaceAddRouting: AnyObject {
    func close()
    func openPin(with dependency: Dependency<PlacePinData>)
    func showMessage(_ message: String)
}

final class PlaceAddRouter: PlaceAddRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<PlaceAddData>) -> UIViewController {
        let router = PlaceAddRouter()
        let viewModel = PlaceAddViewModel(dependency: dependency, router: router)
        let viewController = PlaceAddViewController(viewModel: viewModel)
        router.viewController = viewController
        return viewController
    }

    // MARK: - Navigation

    func close() {
        viewController?.navigationController?.popViewController(animated: true)
    }

    func openPin(with dependency: Dependency<PlacePinData>) {
        viewController?.present(PlacePinRouter.build(with: dependency), animated: true)
    }

    func showMessage(_ message: String) {
        viewController?.showMessage(message)
    }
}
