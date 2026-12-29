import UIKit

protocol HomeRouting: AnyObject {
}

final class HomeRouter: HomeRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<HomeData>) -> UIViewController {
        let router = HomeRouter()
        let viewModel = HomeViewModel(dependency: dependency, router: router)
        let viewController = HomeViewController(viewModel: viewModel)
        router.viewController = viewController
        return viewController
    }
}
