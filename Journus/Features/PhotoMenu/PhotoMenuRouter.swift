import UIKit

protocol PhotoMenuRouting: AnyObject {
    func close(completion: @escaping () -> Void)
}

final class PhotoMenuRouter: PhotoMenuRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<PhotoMenuData>, width: CGFloat) -> UIViewController {
        let router = PhotoMenuRouter()
        let viewModel = PhotoMenuViewModel(dependency: dependency, router: router)
        let viewController = PhotoMenuViewController(viewModel: viewModel)
        router.viewController = viewController
        viewController.fitSheetToContent(width: width)
        return viewController
    }

    // MARK: - Navigation

    func close(completion: @escaping () -> Void) {
        viewController?.dismiss(animated: true, completion: completion)
    }
}
