import UIKit

protocol PlaceEditRouting: AnyObject {
    func close(completion: @escaping () -> Void)
    func showMessage(_ message: String)
}

final class PlaceEditRouter: PlaceEditRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<PlaceEditData>, width: CGFloat) -> UIViewController {
        let router = PlaceEditRouter()
        let viewModel = PlaceEditViewModel(dependency: dependency, router: router)
        let viewController = PlaceEditViewController(viewModel: viewModel)
        router.viewController = viewController
        viewController.fitSheetToContent(width: width)
        return viewController
    }

    // MARK: - Navigation

    func close(completion: @escaping () -> Void) {
        viewController?.dismiss(animated: true, completion: completion)
    }

    func showMessage(_ message: String) {
        viewController?.showMessage(message)
    }
}
