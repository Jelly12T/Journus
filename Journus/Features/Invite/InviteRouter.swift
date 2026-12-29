import UIKit

protocol InviteRouting: AnyObject {
    func close()
    func showError(_ message: String)
    func showErrorAndClose(_ message: String)
    func askDisplayName() async -> String?
    func openClaimName(with dependency: Dependency<ClaimNameData>)
    func openWidgetHint(with dependency: Dependency<WidgetHintData>)
    func openTrip()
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

    func openTrip() {
        viewController?.navigationController?.popToRootViewController(animated: true)
    }

    // MARK: - Alerts

    func showError(_ message: String) {
        viewController?.showMessage(message)
    }

    func showErrorAndClose(_ message: String) {
        viewController?.showMessage(message) { [weak self] in self?.close() }
    }

    func askDisplayName() async -> String? {
        guard let viewController else { return nil }
        return await withCheckedContinuation { continuation in
            let alert = UIAlertController(title: "Mọi người gọi bạn là gì?", message: nil, preferredStyle: .alert)
            let done = UIAlertAction(title: "Xong", style: .default) { [weak alert] _ in
                let name = alert?.textFields?.first?.text?.trimmingCharacters(in: .whitespacesAndNewlines)
                continuation.resume(returning: name)
            }
            done.isEnabled = false
            alert.addTextField { field in
                field.placeholder = "Tên của bạn"
                field.textContentType = .givenName
                field.autocapitalizationType = .words
                field.addAction(UIAction { [weak field, weak done] _ in
                    let text = field?.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    done?.isEnabled = !text.isEmpty
                }, for: .editingChanged)
            }
            alert.addAction(UIAlertAction(title: "Huỷ", style: .cancel) { _ in
                continuation.resume(returning: nil)
            })
            alert.addAction(done)
            viewController.present(alert, animated: true)
        }
    }
}
