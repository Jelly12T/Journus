import UIKit

protocol AccountRouting: AnyObject {
    func close()
    func openLegal(with dependency: Dependency<LegalData>)
    func openMail(to address: String)
    func openAccountDelete(with dependency: Dependency<AccountDeleteData>)
    func openLogin(with dependency: Dependency<LoginData>)
    func showMessage(_ message: String)
}

final class AccountRouter: AccountRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<AccountData>) -> UIViewController {
        let router = AccountRouter()
        let viewModel = AccountViewModel(dependency: dependency, router: router)
        let viewController = AccountViewController(viewModel: viewModel)
        router.viewController = viewController
        return viewController
    }

    // MARK: - Navigation

    func close() {
        viewController?.navigationController?.popViewController(animated: true)
    }

    func openLegal(with dependency: Dependency<LegalData>) {
        viewController?.navigationController?.pushViewController(LegalRouter.build(with: dependency), animated: true)
    }

    func openMail(to address: String) {
        guard let url = URL(string: "mailto:\(address)") else { return }
        UIApplication.shared.open(url) { [weak self] isOpened in
            if !isOpened { self?.showMessage("Máy chưa cài Mail. Bạn viết tới \(address) nhé.") }
        }
    }

    func openAccountDelete(with dependency: Dependency<AccountDeleteData>) {
        guard let viewController else { return }
        let sheet = AccountDeleteRouter.build(with: dependency, width: viewController.view.bounds.width)
        viewController.present(sheet, animated: true)
    }

    func openLogin(with dependency: Dependency<LoginData>) {
        viewController?.navigationController?.setViewControllers([LoginRouter.build(with: dependency)], animated: true)
    }

    func showMessage(_ message: String) {
        viewController?.showMessage(message)
    }
}
