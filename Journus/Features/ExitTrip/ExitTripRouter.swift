import UIKit

protocol ExitTripRouting: AnyObject {
    func close(completion: @escaping () -> Void)
    func showError(_ message: String)
}

final class ExitTripRouter: ExitTripRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<ExitTripData>, width: CGFloat) -> UIViewController {
        let router = ExitTripRouter()
        let viewModel = ExitTripViewModel(dependency: dependency, router: router)
        let viewController = ExitTripViewController(viewModel: viewModel)
        router.viewController = viewController
        viewController.fitSheetToContent(width: width)
        return viewController
    }

    // MARK: - Navigation

    func close(completion: @escaping () -> Void) {
        viewController?.dismiss(animated: true, completion: completion)
    }

    func showError(_ message: String) {
        viewController?.showMessage(message)
    }
}
