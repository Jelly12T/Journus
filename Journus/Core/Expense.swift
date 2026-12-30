import Combine
import Foundation

struct Expense: Codable, Identifiable {
    let id: UUID
    let tripID: UUID
    var title: String
    // Đơn vị đồng
    var amount: Int
    // Các mã người ở đây là Member.id
    var paidBy: UUID
    var splitWith: [UUID]
    var placeID: UUID?
    let createdBy: UUID
    let createdAt: Date
    var deletedAt: Date?

    init(
        tripID: UUID,
        title: String,
        amount: Int,
        paidBy: UUID,
        splitWith: [UUID],
        placeID: UUID? = nil,
        createdBy: UUID,
        createdAt: Date = Date()
    ) {
        id = UUID()
        self.tripID = tripID
        self.title = title
        self.amount = amount
        self.paidBy = paidBy
        self.splitWith = splitWith
        self.placeID = placeID
        self.createdBy = createdBy
        self.createdAt = createdAt
    }
}

// MARK: - Settlement

struct Settlement: Codable, Identifiable {
    let id: UUID
    let tripID: UUID
    let from: UUID
    let to: UUID
    // Đơn vị một phần trăm đồng
    let cents: Int
    let markedBy: UUID?
    let createdAt: Date
    var undoneAt: Date?

    init(tripID: UUID, debt: Debt, markedBy: UUID?, createdAt: Date = Date()) {
        id = UUID()
        self.tripID = tripID
        from = debt.from
        to = debt.to
        cents = debt.cents
        self.markedBy = markedBy
        self.createdAt = createdAt
    }
}

// MARK: - Trip

extension Trip {
    func canEdit(_ expense: Expense, userID: String?) -> Bool {
        guard let member = member(of: userID) else { return false }
        return member.role == .owner || expense.createdBy == member.id || expense.paidBy == member.id
    }

    func canMark(from: UUID, to: UUID, userID: String?) -> Bool {
        let me = member(of: userID)?.id
        return members.contains { ($0.id == from || $0.id == to) && ($0.id == me || $0.userID == nil) }
    }
}

// MARK: - ExpenseStoring

protocol ExpenseStoring: AnyObject {
    var publisher: AnyPublisher<Void, Never> { get }
    var expenses: [Expense] { get }
    var settlements: [Settlement] { get }
    func save(_ expense: Expense) throws
    func save(_ settlement: Settlement) throws
    func remove(ofTrip tripID: UUID) throws
}

extension ExpenseStoring {
    func ledger(of trip: Trip) -> ExpenseLedger {
        ExpenseLedger(
            memberIDs: trip.members.map(\.id),
            expenses: expenses.filter { $0.tripID == trip.id && $0.deletedAt == nil },
            settlements: settlements.filter { $0.tripID == trip.id && $0.undoneAt == nil }
        )
    }

    func recentDuplicate(of expense: Expense, now: Date = Date()) -> Expense? {
        expenses.first {
            $0.tripID == expense.tripID && $0.deletedAt == nil && $0.id != expense.id
                && $0.amount == expense.amount && $0.placeID == expense.placeID
                && now.timeIntervalSince($0.createdAt) <= AppDefaults.duplicateExpenseWindow
        }
    }
}

// MARK: - ExpenseStore

final class ExpenseStore: ExpenseStoring {

    private let expenseStore: JSONFileStore<Expense>
    private let settlementStore: JSONFileStore<Settlement>

    var expenses: [Expense] { expenseStore.items }
    var settlements: [Settlement] { settlementStore.items }
    var publisher: AnyPublisher<Void, Never> {
        expenseStore.publisher.map { _ in }.merge(with: settlementStore.publisher.map { _ in }).eraseToAnyPublisher()
    }

    init(folder: URL = .applicationSupportDirectory) {
        expenseStore = JSONFileStore(fileURL: folder.appending(path: "expenses.json"))
        settlementStore = JSONFileStore(fileURL: folder.appending(path: "settlements.json"))
    }

    func save(_ expense: Expense) throws {
        try expenseStore.save(expense)
    }

    func save(_ settlement: Settlement) throws {
        try settlementStore.save(settlement)
    }

    func remove(ofTrip tripID: UUID) throws {
        try expenseStore.remove { $0.tripID == tripID }
        try settlementStore.remove { $0.tripID == tripID }
    }
}
