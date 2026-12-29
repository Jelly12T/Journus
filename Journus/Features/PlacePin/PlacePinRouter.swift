import UIKit

protocol PlacePinRouting: AnyObject {
    func close(completion: @escaping () -> Void)
}

final class PlacePinRouter: PlacePinRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<PlacePinData>) -> UIViewController {
        let router = PlacePinRouter()
        let viewModel = PlacePinViewModel(dependency: dependency, router: router)
        let viewController = PlacePinViewController(viewModel: viewModel)
        router.viewController = viewController
        viewController.modalPresentationStyle = .fullScreen
        return viewController
    }

    // MARK: - Navigation

    func close(completion: @escaping () -> Void) {
        viewController?.dismiss(animated: true, completion: completion)
    }
}
