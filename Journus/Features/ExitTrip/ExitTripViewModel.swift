import Foundation

final class ExitTripViewModel {

    struct Action {
        let title: String
        let isDanger: Bool
        let removesMyPhotos: Bool
    }

    private let dependency: Dependency<ExitTripData>
    private let router: ExitTripRouting

    init(dependency: Dependency<ExitTripData>, router: ExitTripRouting) {
        self.dependency = dependency
        self.router = router
    }

    private var trip: Trip { dependency.data.trip }
    private var exit: TripExit { trip.exit(for: dependency.services.session.user?.id) }

    // MARK: - Texts

    var title: String {
        exit == .delete ? "Xoá \(trip.name)?" : "Rời \(trip.name)?"
    }

    var message: String {
        exit == .delete
            ? "Lịch trình, ảnh và chi tiêu mất với cả nhóm, không lấy lại được. Ảnh gốc trong máy mỗi người vẫn còn."
            : "Bạn sẽ không còn thấy ảnh, lịch trình và chi tiêu của chuyến này."
    }

    var actions: [Action] {
        switch exit {
        case .delete:
            [Action(title: "Xoá chuyến", isDanger: true, removesMyPhotos: false)]
        case .leave:
            [
                Action(title: "Rời, để ảnh lại cho nhóm", isDanger: false, removesMyPhotos: false),
                Action(title: "Rời và gỡ ảnh của mình", isDanger: true, removesMyPhotos: true)
            ]
        }
    }

    var cancelTitle: String { exit == .delete ? "Giữ lại" : "Ở lại" }

    // MARK: - Actions

    func perform(_ action: Action) {
        do {
            try dependency.services.exit(trip, removesMyPhotos: action.removesMyPhotos)
            router.close(completion: dependency.data.onExit)
        } catch {
            router.showError("Chưa lưu được. Bạn thử lại nhé.")
        }
    }

    func cancel() {
        router.close {}
    }
}
