import UIKit

protocol PhotoCommentsRouting: AnyObject {
    func showMessage(_ message: String)
}

final class PhotoCommentsRouter: PhotoCommentsRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<PhotoCommentsData>) -> UIViewController {
        let router = PhotoCommentsRouter()
        let viewModel = PhotoCommentsViewModel(dependency: dependency, router: router)
        let viewController = PhotoCommentsViewController(viewModel: viewModel)
        router.viewController = viewController
        viewController.sheetPresentationController?.detents = [.medium(), .large()]
        viewController.sheetPresentationController?.preferredCornerRadius = 32
        return viewController
    }

    // MARK: - Navigation

    func showMessage(_ message: String) {
        viewController?.showMessage(message)
    }
}
