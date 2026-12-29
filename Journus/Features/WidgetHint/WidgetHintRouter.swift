import UIKit

protocol WidgetHintRouting: AnyObject {
    func openTrip(with dependency: Dependency<TripData>)
    func close()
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

    static func showIfNeeded(with dependency: Dependency<WidgetHintData>, in navigationController: UINavigationController) async {
        let top = navigationController.topViewController
        guard await dependency.services.onboarding.shouldShowWidgetHint(),
              navigationController.topViewController === top,
              navigationController.presentedViewController == nil else { return }
        navigationController.pushViewController(build(with: dependency), animated: true)
    }

    // MARK: - Navigation

    func openTrip(with dependency: Dependency<TripData>) {
        guard let navigationController = viewController?.navigationController else { return }
        TripRouter.show(with: dependency, in: navigationController, animated: true)
    }

    func close() {
        viewController?.navigationController?.popToRootViewController(animated: true)
    }
}
