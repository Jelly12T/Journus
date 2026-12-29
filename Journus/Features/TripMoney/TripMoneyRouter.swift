import UIKit

protocol TripMoneyRouting: AnyObject {
}

final class TripMoneyRouter: TripMoneyRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<TripMoneyData>) -> UIViewController {
        let router = TripMoneyRouter()
        let viewModel = TripMoneyViewModel(dependency: dependency, router: router)
        let viewController = TripMoneyViewController(viewModel: viewModel)
        router.viewController = viewController
        return viewController
    }
}
