import UIKit

protocol PhotoDetailRouting: AnyObject {
    func close()
    func openMenu(with dependency: Dependency<PhotoMenuData>)
    func openComments(with dependency: Dependency<PhotoCommentsData>)
    func openPlacePick(with dependency: Dependency<PlacePickData>)
    func share(_ url: URL)
    func showMessage(_ message: String)
}

final class PhotoDetailRouter: PhotoDetailRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<PhotoDetailData>) -> UIViewController {
        let router = PhotoDetailRouter()
        let viewModel = PhotoDetailViewModel(dependency: dependency, router: router)
        let viewController = PhotoDetailViewController(viewModel: viewModel)
        router.viewController = viewController
        viewController.modalPresentationStyle = .fullScreen
        return viewController
    }

    // MARK: - Navigation

    func close() {
        viewController?.dismiss(animated: true)
    }

    func openMenu(with dependency: Dependency<PhotoMenuData>) {
        present { PhotoMenuRouter.build(with: dependency, width: $0) }
    }

    func openComments(with dependency: Dependency<PhotoCommentsData>) {
        present { _ in PhotoCommentsRouter.build(with: dependency) }
    }

    func openPlacePick(with dependency: Dependency<PlacePickData>) {
        present { PlacePickRouter.build(with: dependency, width: $0) }
    }

    func share(_ url: URL) {
        present { _ in UIActivityViewController(activityItems: [url], applicationActivities: nil) }
    }

    func showMessage(_ message: String) {
        viewController?.showMessage(message)
    }

    private func present(_ makeSheet: (CGFloat) -> UIViewController) {
        guard let viewController else { return }
        viewController.present(makeSheet(viewController.view.bounds.width), animated: true)
    }
}
