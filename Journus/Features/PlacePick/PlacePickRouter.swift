import UIKit

protocol PlacePickRouting: AnyObject {
    func close()
}

final class PlacePickRouter: PlacePickRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<PlacePickData>, width: CGFloat) -> UIViewController {
        let router = PlacePickRouter()
        let viewModel = PlacePickViewModel(dependency: dependency, router: router)
        let viewController = PlacePickViewController(viewModel: viewModel)
        router.viewController = viewController
        viewController.fitSheetToContent(width: width)
        return viewController
    }

    // MARK: - Navigation

    func close() {
        viewController?.dismiss(animated: true)
    }
}
