import UIKit

protocol TripPickRouting: AnyObject {
    func close(completion: @escaping () -> Void)
}

final class TripPickRouter: TripPickRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<TripPickData>, width: CGFloat) -> UIViewController {
        let router = TripPickRouter()
        let viewModel = TripPickViewModel(dependency: dependency, router: router)
        let viewController = TripPickViewController(viewModel: viewModel)
        router.viewController = viewController
        viewController.fitSheetToContent(width: width)
        return viewController
    }

    // MARK: - Navigation

    func close(completion: @escaping () -> Void) {
        viewController?.dismiss(animated: true, completion: completion)
    }
}
