import UIKit

protocol TripDatesRouting: AnyObject {
    func close()
}

final class TripDatesRouter: TripDatesRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<TripDatesData>, width: CGFloat) -> UIViewController {
        let router = TripDatesRouter()
        let viewModel = TripDatesViewModel(dependency: dependency, router: router)
        let viewController = TripDatesViewController(viewModel: viewModel)
        router.viewController = viewController
        viewController.fitSheetToContent(width: width)
        return viewController
    }

    // MARK: - Navigation

    func close() {
        viewController?.dismiss(animated: true)
    }
}
