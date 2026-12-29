import UIKit

protocol InviteFriendsRouting: AnyObject {
    func close()
    func share(_ text: String, onSent: @escaping () -> Void)
    func showError(_ message: String)
}

final class InviteFriendsRouter: InviteFriendsRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<InviteFriendsData>, width: CGFloat) -> UIViewController {
        let router = InviteFriendsRouter()
        let viewModel = InviteFriendsViewModel(dependency: dependency, router: router)
        let viewController = InviteFriendsViewController(viewModel: viewModel)
        router.viewController = viewController
        viewController.fitSheetToContent(width: width)
        return viewController
    }

    // MARK: - Navigation

    func close() {
        viewController?.dismiss(animated: true)
    }

    func share(_ text: String, onSent: @escaping () -> Void) {
        let sheet = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        sheet.completionWithItemsHandler = { [weak self] _, completed, _, _ in
            guard completed else { return }
            self?.close()
            onSent()
        }
        viewController?.present(sheet, animated: true)
    }

    func showError(_ message: String) {
        viewController?.showMessage(message)
    }
}
