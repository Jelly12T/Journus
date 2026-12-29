import UIKit

protocol WidgetHintRouting: AnyObject {
    func openTrip()
}

final class WidgetHintRouter: WidgetHintRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<WidgetHintData>) -> UIViewController {
        let router = WidgetHintRouter()
        let viewModel = WidgetHintViewModel(dependency: dependency, router: router)
        let viewController = WidgetHintViewController(viewModel: viewModel)
        router.viewController = viewController
        return viewController
    }

    // MARK: - Navigation

    func openTrip() {
        viewController?.navigationController?.popToRootViewController(animated: true)
    }
}
