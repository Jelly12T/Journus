import UIKit

protocol TripInfoRouting: AnyObject {
    func close()
    func closeTrip()
    func openDates(with dependency: Dependency<TripDatesData>)
    func openInvite(with dependency: Dependency<InviteFriendsData>)
    func openExitTrip(with dependency: Dependency<ExitTripData>)
    func showMessage(_ message: String)
}

final class TripInfoRouter: TripInfoRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<TripInfoData>) -> UIViewController {
        let router = TripInfoRouter()
        let viewModel = TripInfoViewModel(dependency: dependency, router: router)
        let viewController = TripInfoViewController(viewModel: viewModel)
        router.viewController = viewController
        return viewController
    }

    // MARK: - Navigation

    func close() {
        viewController?.navigationController?.popViewController(animated: true)
    }

    func closeTrip() {
        viewController?.navigationController?.popToRootViewController(animated: true)
    }

    func openDates(with dependency: Dependency<TripDatesData>) {
        present { TripDatesRouter.build(with: dependency, width: $0) }
    }

    func openInvite(with dependency: Dependency<InviteFriendsData>) {
        present { InviteFriendsRouter.build(with: dependency, width: $0) }
    }

    func openExitTrip(with dependency: Dependency<ExitTripData>) {
        present { ExitTripRouter.build(with: dependency, width: $0) }
    }

    func showMessage(_ message: String) {
        viewController?.showMessage(message)
    }

    private func present(_ makeSheet: (CGFloat) -> UIViewController) {
        guard let viewController else { return }
        viewController.present(makeSheet(viewController.view.bounds.width), animated: true)
    }
}
