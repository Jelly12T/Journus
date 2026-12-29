import UIKit

protocol LoginRouting: AnyObject {
    func openHome(with dependency: Dependency<HomeData>, invite: InviteLink?)
    func openLegal(with dependency: Dependency<LegalData>)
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

    func openHome(with dependency: Dependency<HomeData>, invite: InviteLink?) {
        let screens = HomeRouter.stack(with: dependency, invite: invite)
        viewController?.navigationController?.setViewControllers(screens, animated: true)
    }

    func openLegal(with dependency: Dependency<LegalData>) {
        viewController?.navigationController?.pushViewController(LegalRouter.build(with: dependency), animated: true)
    }
}
