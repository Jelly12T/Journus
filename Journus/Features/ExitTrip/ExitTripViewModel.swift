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
            : ["Bạn sẽ không còn thấy ảnh, lịch trình và chi tiêu của chuyến này.", debtNote].compactMap { $0 }.joined(separator: " ")
    }

    private var debtNote: String? {
        let userID = dependency.services.session.user?.id
        guard let me = trip.member(of: userID)?.id else { return nil }
        let debts = dependency.services.expenses.ledger(of: trip).debts.filter { $0.from == me || $0.to == me }
        guard let first = debts.first else { return nil }
        let isPayer = first.from == me
        let amount = "\(MoneyText.text(cents: debts.map(\.cents).reduce(0, +))) đ"
        let people = debts.count == 1
            ? trip.name(ofMember: isPayer ? first.to : first.from, for: userID)
            : "\(debts.count) người"
        return isPayer ? "Bạn còn cần trả \(people) \(amount)." : "Bạn còn được nhận \(amount) từ \(people)."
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
