import UIKit

protocol TripPlanRouting: AnyObject {
    func openDates(with dependency: Dependency<TripDatesData>)
    func showError(_ message: String)
}

final class TripPlanRouter: TripPlanRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<TripPlanData>) -> UIViewController {
        let router = TripPlanRouter()
        let viewModel = TripPlanViewModel(dependency: dependency, router: router)
        let viewController = TripPlanViewController(viewModel: viewModel)
        router.viewController = viewController
        return viewController
    }

    // MARK: - Navigation

    func openDates(with dependency: Dependency<TripDatesData>) {
        guard let viewController else { return }
        let sheet = TripDatesRouter.build(with: dependency, width: viewController.view.bounds.width)
        viewController.present(sheet, animated: true)
    }

    func showError(_ message: String) {
        viewController?.showMessage(message)
    }
}
