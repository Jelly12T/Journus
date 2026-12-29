import UIKit

protocol TripPhotosRouting: AnyObject {
    func openPhoto()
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

    func openPhoto() {
        viewController?.showMessage("Màn xem một tấm ảnh chưa làm.")
    }
}
