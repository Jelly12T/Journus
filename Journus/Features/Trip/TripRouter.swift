import UIKit

protocol TripRouting: AnyObject {
    func close()
    func openInfo(with dependency: Dependency<TripInfoData>)
    func openInvite(with dependency: Dependency<InviteFriendsData>)
    func openCamera(with dependency: Dependency<CameraData>)
    func openImport()
    func openPlaceAdd()
    func openMoneyAdd()
}

final class TripRouter: TripRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<TripData>) -> UIViewController {
        let router = TripRouter()
        let viewModel = TripViewModel(dependency: dependency, router: router)
        let viewController = TripViewController(viewModel: viewModel, tabs: [
            .photos: TripPhotosRouter.build(with: dependency.with(TripPhotosData(
                tripID: dependency.data.tripID,
                focusPhotoID: dependency.data.focusPhotoID,
                onCapture: { [weak viewModel] in viewModel?.openCamera() }
            ))),
            .plan: TripPlanRouter.build(with: dependency.with(TripPlanData(
                tripID: dependency.data.tripID,
                onAddPlace: { [weak viewModel] in viewModel?.addPlace() },
                onInvite: { [weak viewModel] in viewModel?.inviteFriends() }
            ))),
            .money: TripMoneyRouter.build(with: dependency.with(TripMoneyData()))
        ])
        router.viewController = viewController
        return viewController
    }

    static func show(with dependency: Dependency<TripData>, in navigationController: UINavigationController, animated: Bool) {
        let home = navigationController.viewControllers.first
        navigationController.setViewControllers([home, build(with: dependency)].compactMap { $0 }, animated: animated)
    }

    // MARK: - Navigation

    func close() {
        viewController?.navigationController?.popToRootViewController(animated: true)
    }

    func openInfo(with dependency: Dependency<TripInfoData>) {
        viewController?.navigationController?.pushViewController(TripInfoRouter.build(with: dependency), animated: true)
    }

    func openInvite(with dependency: Dependency<InviteFriendsData>) {
        guard let viewController else { return }
        let sheet = InviteFriendsRouter.build(with: dependency, width: viewController.view.bounds.width)
        viewController.present(sheet, animated: true)
    }

    func openCamera(with dependency: Dependency<CameraData>) {
        viewController?.present(CameraRouter.build(with: dependency), animated: true)
    }

    func openImport() {
        viewController?.showMessage("Màn Lấy ảnh từ máy chưa làm.")
    }

    func openPlaceAdd() {
        viewController?.showMessage("Màn Thêm nơi chưa làm.")
    }

    func openMoneyAdd() {
        viewController?.showMessage("Màn Thêm khoản chi chưa làm.")
    }
}
