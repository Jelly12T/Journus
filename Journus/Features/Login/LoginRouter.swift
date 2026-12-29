import UIKit

protocol LoginRouting: AnyObject {
    func openHome(with dependency: Dependency<HomeData>)
}

final class LoginRouter: LoginRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<LoginData>) -> UIViewController {
        let router = LoginRouter()
        let viewModel = LoginViewModel(dependency: dependency, router: router)
        let viewController = LoginViewController(viewModel: viewModel)
        router.viewController = viewController
        return viewController
    }

    // MARK: - Navigation

    func openHome(with dependency: Dependency<HomeData>) {
        let home = HomeRouter.build(with: dependency)
        viewController?.navigationController?.setViewControllers([home], animated: true)
    }
}
