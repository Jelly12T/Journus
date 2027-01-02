import UIKit

protocol RecapVideoRouting: AnyObject {
    func close(completion: (() -> Void)?)
    func showError(_ message: String, onClose: @escaping () -> Void)
}

final class RecapVideoRouter: RecapVideoRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<RecapVideoData>, width: CGFloat) -> UIViewController {
        let router = RecapVideoRouter()
        let viewModel = RecapVideoViewModel(dependency: dependency, router: router)
        let viewController = RecapVideoViewController(viewModel: viewModel)
        router.viewController = viewController
        viewController.fitSheetToContent(width: width, bottomSpacing: 26)
        return viewController
    }

    // MARK: - Navigation

    func close(completion: (() -> Void)?) {
        viewController?.dismiss(animated: true, completion: completion)
    }

    func showError(_ message: String, onClose: @escaping () -> Void) {
        viewController?.showMessage(message, onClose: onClose)
    }
}
