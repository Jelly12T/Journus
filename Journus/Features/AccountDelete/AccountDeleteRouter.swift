import UIKit

protocol AccountDeleteRouting: AnyObject {
    func close(completion: @escaping () -> Void)
    func showMessage(_ message: String)
}

final class AccountDeleteRouter: AccountDeleteRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<AccountDeleteData>, width: CGFloat) -> UIViewController {
        let router = AccountDeleteRouter()
        let viewModel = AccountDeleteViewModel(dependency: dependency, router: router)
        let viewController = AccountDeleteViewController(viewModel: viewModel)
        router.viewController = viewController
        viewController.fitSheetToContent(width: width)
        return viewController
    }

    // MARK: - Navigation

    func close(completion: @escaping () -> Void) {
        viewController?.dismiss(animated: true, completion: completion)
    }

    func showMessage(_ message: String) {
        viewController?.showMessage(message)
    }
}
