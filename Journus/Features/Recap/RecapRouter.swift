import UIKit

protocol RecapRouting: AnyObject {
    func close()
    func openVideo(with dependency: Dependency<RecapVideoData>)
    func share(_ url: URL)
    func showMessage(_ message: String)
}

final class RecapRouter: RecapRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<RecapData>) -> UIViewController {
        let router = RecapRouter()
        let viewModel = RecapViewModel(dependency: dependency, router: router)
        let viewController = RecapViewController(viewModel: viewModel)
        router.viewController = viewController
        viewController.modalPresentationStyle = .fullScreen
        return viewController
    }

    // MARK: - Navigation

    func close() {
        viewController?.dismiss(animated: true)
    }

    func openVideo(with dependency: Dependency<RecapVideoData>) {
        guard let viewController else { return }
        viewController.present(RecapVideoRouter.build(with: dependency, width: viewController.view.bounds.width), animated: true)
    }

    func share(_ url: URL) {
        viewController?.present(UIActivityViewController(activityItems: [url], applicationActivities: nil), animated: true)
    }

    func showMessage(_ message: String) {
        viewController?.showMessage(message)
    }
}
