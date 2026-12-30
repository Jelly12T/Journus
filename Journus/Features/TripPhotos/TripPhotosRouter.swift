import UIKit

protocol TripPhotosRouting: AnyObject {
    func openPhoto(with dependency: Dependency<PhotoDetailData>)
    func openRecap(with dependency: Dependency<RecapData>)
}

final class TripPhotosRouter: TripPhotosRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<TripPhotosData>) -> UIViewController {
        let router = TripPhotosRouter()
        let viewModel = TripPhotosViewModel(dependency: dependency, router: router)
        let viewController = TripPhotosViewController(viewModel: viewModel)
        router.viewController = viewController
        return viewController
    }

    // MARK: - Navigation

    func openPhoto(with dependency: Dependency<PhotoDetailData>) {
        viewController?.present(PhotoDetailRouter.build(with: dependency), animated: true)
    }

    func openRecap(with dependency: Dependency<RecapData>) {
        viewController?.present(RecapRouter.build(with: dependency), animated: true)
    }
}
