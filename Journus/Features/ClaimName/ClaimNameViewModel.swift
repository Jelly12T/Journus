import Foundation

final class ClaimNameViewModel {

    private let dependency: Dependency<ClaimNameData>
    private let router: ClaimNameRouting

    var names: [UnclaimedName] { dependency.data.names }
    var firstColorIndex: Int { dependency.data.firstColorIndex }
    var singleName: UnclaimedName? { names.count == 1 ? names.first : nil }

    init(dependency: Dependency<ClaimNameData>, router: ClaimNameRouting) {
        self.dependency = dependency
        self.router = router
    }

    // MARK: - Texts

    var title: String {
        singleName.map { "Bạn là \($0.name) phải không?" } ?? "Bạn là ai trong nhóm?"
    }

    var subtitle: String {
        singleName == nil ? "Nhóm đã ghi sẵn những tên này." : "Nhóm đã ghi sẵn tên này, đang chờ bạn."
    }

    func buttonTitle(for name: UnclaimedName) -> String {
        singleName == nil ? name.name : "Đúng, mình là \(name.name)"
    }

    // MARK: - Actions

    func pick(_ name: UnclaimedName?) {
        router.close { [onPick = dependency.data.onPick] in onPick(name) }
    }
}
