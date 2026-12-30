import UIKit

protocol TripMoneyRouting: AnyObject {
    func openExpense(with dependency: Dependency<ExpenseEditData>)
    func showError(_ message: String)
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

    // MARK: - Navigation

    func openExpense(with dependency: Dependency<ExpenseEditData>) {
        viewController?.navigationController?.pushViewController(ExpenseEditRouter.build(with: dependency), animated: true)
    }

    func showError(_ message: String) {
        viewController?.showMessage(message)
    }
}
