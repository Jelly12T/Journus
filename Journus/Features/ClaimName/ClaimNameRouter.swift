import UIKit

protocol ClaimNameRouting: AnyObject {
    func close(completion: @escaping () -> Void)
}

final class ClaimNameRouter: ClaimNameRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<ClaimNameData>, width: CGFloat) -> UIViewController {
        let router = ClaimNameRouter()
        let viewModel = ClaimNameViewModel(dependency: dependency, router: router)
        let viewController = ClaimNameViewController(viewModel: viewModel)
        router.viewController = viewController

        let height = viewController.view.systemLayoutSizeFitting(
            CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        ).height
        viewController.sheetPresentationController?.detents = [.custom { _ in height }]
        viewController.sheetPresentationController?.preferredCornerRadius = 26
        return viewController
    }

    // MARK: - Navigation

    func close(completion: @escaping () -> Void) {
        viewController?.dismiss(animated: true, completion: completion)
    }
}
