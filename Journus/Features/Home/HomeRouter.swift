import UIKit

protocol HomeRouting: AnyObject {
    func openInvite(with dependency: Dependency<InviteData>)
    func openNewTrip()
    func openCamera()
    func openRecap()
}

final class HomeRouter: HomeRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<HomeData>) -> UIViewController {
        let router = HomeRouter()
        let viewModel = HomeViewModel(dependency: dependency, router: router)
        let viewController = HomeViewController(viewModel: viewModel)
        router.viewController = viewController
        return viewController
    }

    static func stack(with dependency: Dependency<HomeData>, invite: InviteLink?) -> [UIViewController] {
        let home = build(with: dependency)
        guard let invite else { return [home] }
        return [home, InviteRouter.build(with: dependency.with(InviteData(link: invite)))]
    }

    // MARK: - Navigation

    func openInvite(with dependency: Dependency<InviteData>) {
        let invite = InviteRouter.build(with: dependency)
        viewController?.navigationController?.pushViewController(invite, animated: true)
    }

    func openNewTrip() {
        viewController?.showMessage("Màn Chuyến mới chưa làm.")
    }

    func openCamera() {
        viewController?.showMessage("Màn Máy ảnh chưa làm.")
    }

    func openRecap() {
        viewController?.showMessage("Màn Hồi ức chưa làm.")
    }
}
