import Combine
import Foundation

final class TripMoneyViewModel {

    @Published private(set) var content: MoneyContent?

    private let dependency: Dependency<TripMoneyData>
    private let router: TripMoneyRouting
    // Việc làm từ lúc mở tab thì Hoàn tác nằm tại chỗ
    private var enteredAt = Date()
    private var isOwnOpen = false
    private var areOthersOpen = false
    private var openSettlementID: UUID?
    private var cancellables = Set<AnyCancellable>()

    private var services: AppServices { dependency.services }
    private var userID: String? { services.session.user?.id }
    private var trip: Trip? { services.trips.trips.first { $0.id == dependency.data.tripID } }

    init(dependency: Dependency<TripMoneyData>, router: TripMoneyRouting) {
        self.dependency = dependency
        self.router = router
        services.expenses.publisher
            .merge(with: services.trips.tripsPublisher.map { _ in })
            .sink { [weak self] in self?.refresh() }
            .store(in: &cancellables)
    }

    // MARK: - Lifecycle

    func enter() {
        enteredAt = Date()
        isOwnOpen = false
        areOthersOpen = false
        openSettlementID = nil
        refresh()
    }

    private func refresh() {
        guard let trip else { return }
        content = MoneyBuilder(
            trip: trip,
            userID: userID,
            expenses: services.expenses.expenses.filter { $0.tripID == trip.id },
            settlements: services.expenses.settlements.filter { $0.tripID == trip.id && $0.undoneAt == nil },
            enteredAt: enteredAt
        ).content(isOwnOpen: isOwnOpen, areOthersOpen: areOthersOpen, openSettlementID: openSettlementID)
    }

    // MARK: - Debts

    func toggleOwn() {
        isOwnOpen.toggle()
        refresh()
    }

    func toggleOthers() {
        areOthersOpen.toggle()
        refresh()
    }

    func mark(_ line: MoneyContent.DebtLine) {
        if let id = line.settlementID { return undoSettlement(id) }
        guard let trip else { return }
        let settlement = Settlement(tripID: trip.id, debt: line.debt, markedBy: trip.member(of: userID)?.id)
        perform { try services.expenses.save(settlement) }
    }

    func toggleSettlement(_ id: UUID) {
        openSettlementID = openSettlementID == id ? nil : id
        refresh()
    }

    func undoSettlement(_ id: UUID) {
        guard var settlement = services.expenses.settlements.first(where: { $0.id == id }) else { return }
        settlement.undoneAt = Date()
        perform { try services.expenses.save(settlement) }
    }

    // MARK: - Expenses

    func openExpense(_ id: UUID) {
        router.openExpense(with: dependency.with(ExpenseEditData(tripID: dependency.data.tripID, expenseID: id)))
    }

    func restoreExpense(_ id: UUID) {
        guard var expense = services.expenses.expenses.first(where: { $0.id == id }) else { return }
        expense.deletedAt = nil
        perform { try services.expenses.save(expense) }
    }

    private func perform(_ action: () throws -> Void) {
        do {
            try action()
        } catch {
            router.showError("Chưa lưu được. Bạn thử lại nhé.")
        }
    }
}
