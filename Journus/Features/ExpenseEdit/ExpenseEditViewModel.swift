import Combine
import UIKit

final class ExpenseEditViewModel {

    enum Mode {
        case add
        case edit
        case readOnly
    }

    struct Person {
        let id: UUID
        let name: String
        let isOn: Bool
    }

    struct Content {
        let amount: String
        let summary: String
        let share: String
        let payers: [Person]
        let sharers: [Person]
        let isOpen: Bool
    }

    @Published private(set) var content: Content?
    @Published private(set) var errorMessage: String?

    let mode: Mode
    var title: String

    private let dependency: Dependency<ExpenseEditData>
    private let router: ExpenseEditRouting
    private let trip: Trip?
    private let expense: Expense?
    private let people: [Member]
    private var digits: String
    private var payerID: UUID?
    private var sharerIDs: Set<UUID>
    private var isOpen: Bool

    private var services: AppServices { dependency.services }
    private var userID: String? { services.session.user?.id }
    private var me: UUID? { trip?.member(of: userID)?.id }
    private var amount: Int { Int(digits) ?? 0 }

    init(dependency: Dependency<ExpenseEditData>, router: ExpenseEditRouting) {
        self.dependency = dependency
        self.router = router
        let services = dependency.services
        let userID = services.session.user?.id
        let trip = services.trips.trips.first { $0.id == dependency.data.tripID }
        let expense = services.expenses.expenses.first { $0.id == dependency.data.expenseID }
        self.trip = trip
        self.expense = expense
        if let trip, let expense {
            mode = trip.canEdit(expense, userID: userID) ? .edit : .readOnly
        } else {
            mode = .add
        }
        // Người đã rời chuyến vẫn hiện ở khoản cũ có tên họ
        let involved = Set((expense?.splitWith ?? []) + [expense?.paidBy].compactMap { $0 })
        people = trip?.members.filter { $0.leftAt == nil || involved.contains($0.id) } ?? []
        title = expense?.title ?? ""
        digits = expense.map { String($0.amount) } ?? ""
        payerID = expense?.paidBy ?? trip?.member(of: userID)?.id ?? trip?.activeMembers.first?.id
        sharerIDs = Set(expense?.splitWith ?? trip?.activeMembers.map(\.id) ?? [])
        isOpen = mode == .readOnly
        refresh()
    }

    // MARK: - Lifecycle

    func start() {
        services.location.startIfAllowed(for: self)
    }

    func stop() {
        services.location.stop(for: self)
    }

    // MARK: - Content

    var cover: UIImage? { services.cover(ofTrip: dependency.data.tripID) }

    var screenTitle: String {
        switch mode {
        case .add: "Thêm khoản chi"
        case .edit: "Sửa khoản chi"
        case .readOnly: "Khoản chi"
        }
    }

    var payerTitle: String { mode == .readOnly ? "Người trả" : "Ai trả?" }
    var sharerTitle: String { mode == .readOnly ? "Chia cho" : "Chia cho ai?" }

    var readOnlyHint: String {
        // Người trả chưa vào app thì nhắn người đã ghi
        let payer = people.first { $0.id == payerID && $0.userID != nil }
        guard let id = payer?.id ?? expense?.createdBy else { return "" }
        return "Muốn sửa thì nhắn \(name(id)), hoặc chủ chuyến."
    }

    private func refresh() {
        content = Content(
            amount: MoneyText.text(amount: amount),
            summary: summary(),
            share: shareText(),
            payers: people.map { Person(id: $0.id, name: name($0.id), isOn: $0.id == payerID) },
            sharers: people.map { Person(id: $0.id, name: name($0.id), isOn: sharerIDs.contains($0.id)) },
            isOpen: isOpen
        )
    }

    private func summary() -> String {
        let everyone = Set(trip?.activeMembers.map(\.id) ?? [])
        let split = sharerIDs == everyone
            ? "chia đều cả nhóm"
            : sharerIDs.isEmpty ? "chưa chia cho ai" : "chia \(sharerIDs.count) người"
        return "\(payerID.map(name) ?? "") trả, \(split)"
    }

    private func shareText() -> String {
        guard !sharerIDs.isEmpty else { return "Chọn người cùng chia" }
        guard amount > 0 else { return "" }
        let share = MoneyText.text(cents: ExpenseLedger.share(of: amount, among: sharerIDs.count))
        guard mode == .readOnly else { return "Mỗi người \(share) đ" }
        guard let me, sharerIDs.contains(me) else { return "Bạn không chia khoản này" }
        return "Phần của bạn \(share) đ"
    }

    private func name(_ id: UUID) -> String {
        trip?.name(ofMember: id, for: userID) ?? ""
    }

    // MARK: - Edit

    func type(_ key: String) {
        let text = (digits + key).drop { $0 == "0" }
        guard text.count <= AppDefaults.amountMaxDigits else { return }
        setDigits(String(text))
    }

    func deleteDigit() {
        setDigits(String(digits.dropLast()))
    }

    private func setDigits(_ digits: String) {
        self.digits = digits
        didEdit()
    }

    func pickPayer(_ id: UUID) {
        payerID = id
        didEdit()
    }

    func toggleSharer(_ id: UUID) {
        if sharerIDs.remove(id) == nil { sharerIDs.insert(id) }
        didEdit()
    }

    func toggleOpen() {
        isOpen.toggle()
        refresh()
    }

    private func didEdit() {
        errorMessage = nil
        refresh()
    }

    // MARK: - Finish

    func close() {
        router.close()
    }

    func save() {
        guard amount > 0 else { return errorMessage = "Nhập số tiền trước đã." }
        guard !sharerIDs.isEmpty else { return errorMessage = "Chọn ít nhất một người để chia." }
        guard let edited = editedExpense() else { return errorMessage = "Chưa lưu được. Bạn thử lại nhé." }
        guard mode == .add, let duplicate = services.expenses.recentDuplicate(of: edited) else { return store(edited) }
        let author = duplicate.createdBy == me ? "bạn" : name(duplicate.createdBy)
        router.confirmDuplicate(
            title: "Khoản này \(author) vừa ghi rồi?",
            message: "\(duplicate.title), \(MoneyText.text(amount: duplicate.amount)) đ"
        ) { [weak self] in self?.store(edited) }
    }

    func delete() {
        guard var expense else { return }
        expense.deletedAt = Date()
        store(expense)
    }

    private func editedExpense() -> Expense? {
        guard let trip, let payerID, let me else { return nil }
        let place = expense == nil ? currentPlace(in: trip) : place(expense?.placeID)
        let typed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let title = typed.isEmpty ? place?.name ?? "Khoản chi" : typed
        let sharers = people.map(\.id).filter(sharerIDs.contains)
        guard var expense else {
            return Expense(
                tripID: trip.id,
                title: title,
                amount: amount,
                paidBy: payerID,
                splitWith: sharers,
                placeID: place?.id,
                createdBy: me
            )
        }
        expense.title = title
        expense.amount = amount
        expense.paidBy = payerID
        expense.splitWith = sharers
        return expense
    }

    private func store(_ expense: Expense) {
        do {
            try services.expenses.save(expense)
            router.close()
        } catch {
            errorMessage = "Chưa lưu được. Bạn thử lại nhé."
        }
    }

    // MARK: - Place

    // Cùng cách chọn nơi như lúc chụp ảnh
    private func currentPlace(in trip: Trip) -> Place? {
        switch services.capture.target(at: services.location.point, openedIn: trip.id) {
        case .trip(_, .today(let place)), .trip(_, .otherDay(let place)): place
        case .outsideDates(_, let place): place
        case .trip, .loose: nil
        }
    }

    private func place(_ id: UUID?) -> Place? {
        services.places.all.first { $0.id == id }
    }
}
