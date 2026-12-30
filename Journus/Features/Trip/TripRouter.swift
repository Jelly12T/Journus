import UIKit

protocol TripRouting: AnyObject {
    func close()
    func openInfo(with dependency: Dependency<TripInfoData>)
    func openInvite(with dependency: Dependency<InviteFriendsData>)
    func openCamera(with dependency: Dependency<CameraData>)
    func openImport(with dependency: Dependency<ImportPhotosData>)
    func openPlaceAdd(with dependency: Dependency<PlaceAddData>)
    func openExpenseAdd(with dependency: Dependency<ExpenseEditData>)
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
                focusPhoto: viewModel.focusPhoto.eraseToAnyPublisher(),
                onCapture: { [weak viewModel] in viewModel?.openCamera() }
            ))),
            .plan: TripPlanRouter.build(with: dependency.with(TripPlanData(
                tripID: dependency.data.tripID,
                onSelectDay: { [weak viewModel] in viewModel?.selectedDay = $0 },
                onAddPlace: { [weak viewModel] in viewModel?.addPlace() },
                onInvite: { [weak viewModel] in viewModel?.inviteFriends() },
                onOpenPhoto: { [weak viewModel] in viewModel?.showPhoto($0) }
            ))),
            .money: TripMoneyRouter.build(with: dependency.with(TripMoneyData(tripID: dependency.data.tripID)))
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

    func openImport(with dependency: Dependency<ImportPhotosData>) {
        viewController?.present(ImportPhotosRouter.build(with: dependency), animated: true)
    }

    func openPlaceAdd(with dependency: Dependency<PlaceAddData>) {
        viewController?.navigationController?.pushViewController(PlaceAddRouter.build(with: dependency), animated: true)
    }

    func openExpenseAdd(with dependency: Dependency<ExpenseEditData>) {
        viewController?.navigationController?.pushViewController(ExpenseEditRouter.build(with: dependency), animated: true)
    }
}
