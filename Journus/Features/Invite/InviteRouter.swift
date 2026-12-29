import UIKit

protocol InviteRouting: AnyObject {
    func close()
    func showError(_ message: String)
    func showErrorAndClose(_ message: String)
    func askDisplayName() async -> String?
    func openClaimName(with dependency: Dependency<ClaimNameData>)
    func openWidgetHint(with dependency: Dependency<WidgetHintData>)
    func openTrip(with dependency: Dependency<TripData>)
}

final class InviteRouter: InviteRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<InviteData>) -> UIViewController {
        let router = InviteRouter()
        let viewModel = InviteViewModel(dependency: dependency, router: router)
        let viewController = InviteViewController(viewModel: viewModel)
        router.viewController = viewController
        return viewController
    }

    // MARK: - Navigation

    func close() {
        viewController?.navigationController?.popToRootViewController(animated: true)
    }

    func openClaimName(with dependency: Dependency<ClaimNameData>) {
        guard let viewController else { return }
        let sheet = ClaimNameRouter.build(with: dependency, width: viewController.view.bounds.width)
        viewController.present(sheet, animated: true)
    }

    func openWidgetHint(with dependency: Dependency<WidgetHintData>) {
        let hint = WidgetHintRouter.build(with: dependency)
        viewController?.navigationController?.pushViewController(hint, animated: true)
    }

    func openTrip(with dependency: Dependency<TripData>) {
        guard let navigationController = viewController?.navigationController else { return }
        TripRouter.show(with: dependency, in: navigationController, animated: true)
    }

    // MARK: - Alerts

    func showError(_ message: String) {
        viewController?.showMessage(message)
    }

    func showErrorAndClose(_ message: String) {
        viewController?.showMessage(message) { [weak self] in self?.close() }
    }

    func askDisplayName() async -> String? {
        await viewController?.askDisplayName()
    }
}
