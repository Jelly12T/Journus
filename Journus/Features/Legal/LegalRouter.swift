import UIKit

protocol LegalRouting: AnyObject {
    func close()
}

final class LegalRouter: LegalRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<LegalData>) -> UIViewController {
        let router = LegalRouter()
        let viewModel = LegalViewModel(dependency: dependency, router: router)
        let viewController = LegalViewController(viewModel: viewModel)
        router.viewController = viewController
        return viewController
    }

    // MARK: - Navigation

    func close() {
        viewController?.navigationController?.popViewController(animated: true)
    }
}
