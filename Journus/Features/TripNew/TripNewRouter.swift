import UIKit

protocol TripNewRouting: AnyObject {
    func close()
    func askDisplayName() async -> String?
    func openDates(with dependency: Dependency<TripDatesData>)
    func openTrip(with dependency: Dependency<TripData>)
}

final class TripNewRouter: TripNewRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<TripNewData>) -> UIViewController {
        let router = TripNewRouter()
        let viewModel = TripNewViewModel(dependency: dependency, router: router)
        let viewController = TripNewViewController(viewModel: viewModel)
        router.viewController = viewController
        return viewController
    }

    // MARK: - Navigation

    func close() {
        viewController?.navigationController?.popViewController(animated: true)
    }

    func askDisplayName() async -> String? {
        await viewController?.askDisplayName()
    }

    func openDates(with dependency: Dependency<TripDatesData>) {
        guard let viewController else { return }
        let sheet = TripDatesRouter.build(with: dependency, width: viewController.view.bounds.width)
        viewController.present(sheet, animated: true)
    }

    func openTrip(with dependency: Dependency<TripData>) {
        guard let navigationController = viewController?.navigationController else { return }
        TripRouter.show(with: dependency, in: navigationController, animated: true)
    }
}
