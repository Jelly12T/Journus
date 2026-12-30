import UIKit

protocol CameraDoneRouting: AnyObject {
    func retake()
    func openPlacePick(with dependency: Dependency<PlacePickData>)
    func openTrip(with dependency: Dependency<TripData>)
    func finishLoose(with dependency: Dependency<TripNewData>)
}

final class CameraDoneRouter: CameraDoneRouting {

    private weak var viewController: UIViewController?

    private var host: UINavigationController? {
        viewController?.navigationController?.presentingViewController as? UINavigationController
    }

    // MARK: - Build

    static func build(with dependency: Dependency<CameraDoneData>) -> UIViewController {
        let router = CameraDoneRouter()
        let viewModel = CameraDoneViewModel(dependency: dependency, router: router)
        let viewController = CameraDoneViewController(viewModel: viewModel)
        router.viewController = viewController
        return viewController
    }

    // MARK: - Navigation

    func retake() {
        viewController?.navigationController?.popViewController(animated: false)
    }

    func openPlacePick(with dependency: Dependency<PlacePickData>) {
        guard let viewController else { return }
        let sheet = PlacePickRouter.build(with: dependency, width: viewController.view.bounds.width)
        viewController.present(sheet, animated: true)
    }

    func openTrip(with dependency: Dependency<TripData>) {
        guard let host else { return }
        TripRouter.show(with: dependency, in: host, animated: false)
        host.dismiss(animated: true) {
            Task {
                await dependency.services.photos.exportOriginals()
                let hint = dependency.with(WidgetHintData(tripID: dependency.data.tripID))
                await WidgetHintRouter.showIfNeeded(with: hint, in: host)
            }
        }
    }

    func finishLoose(with dependency: Dependency<TripNewData>) {
        guard let host else { return }
        host.dismiss(animated: true) {
            Task {
                await dependency.services.photos.exportOriginals()
                guard host.presentedViewController == nil else { return }
                guard dependency.services.session.user != nil else {
                    return host.showMessage("Đã lưu ảnh. Đăng nhập để tạo chuyến và gửi ảnh cho cả nhóm nhé.")
                }
                host.confirm(
                    title: "Đã lưu vào Ảnh lẻ",
                    message: "Có chuyến đang đi thì ảnh tự vào chuyến và gửi được cho cả nhóm.",
                    action: "Tạo chuyến",
                    cancel: "Để sau"
                ) {
                    host.pushViewController(TripNewRouter.build(with: dependency), animated: true)
                }
            }
        }
    }
}
