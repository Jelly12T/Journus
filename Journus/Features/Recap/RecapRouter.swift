import UIKit

protocol RecapRouting: AnyObject {
    func close()
}

final class RecapRouter: RecapRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<RecapData>) -> UIViewController {
        let router = RecapRouter()
        let viewModel = RecapViewModel(dependency: dependency, router: router)
        let viewController = RecapViewController(viewModel: viewModel)
        router.viewController = viewController
        viewController.modalPresentationStyle = .fullScreen
        return viewController
    }

    // MARK: - Navigation

    func close() {
        viewController?.dismiss(animated: true)
    }
}
