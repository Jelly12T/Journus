import Foundation

struct MoneyContent {

    struct DebtLine {
        let debt: Debt
        let title: String
        let amount: String
        let action: String?
        let settlementID: UUID?

        var isDone: Bool { settlementID != nil }
    }

    struct Summary {
        let title: String
        let amount: String
        let isOpen: Bool
    }

    struct Row {

        enum Kind {
            case expense
            case deletedExpense
            case settlement(isOpen: Bool, canUndo: Bool)
        }

        let id: UUID
        let kind: Kind
        let title: String
        let detail: String
        let amount: String
    }

    let own: [DebtLine]
    // Chỉ có khi từ hai khoản nợ trở lên
    let summary: Summary?
    let clearTitle: String
    let others: [DebtLine]
    let areOthersOpen: Bool
    let total: String
    let rows: [Row]

    var isEmpty: Bool { rows.isEmpty }
}

// MARK: - MoneyBuilder

struct MoneyBuilder {

    let trip: Trip
    let userID: String?
    let expenses: [Expense]
    let settlements: [Settlement]
    let enteredAt: Date

    private var me: UUID? { trip.member(of: userID)?.id }
    private var liveExpenses: [Expense] { expenses.filter { $0.deletedAt == nil } }

    func content(isOwnOpen: Bool, areOthersOpen: Bool, openSettlementID: UUID?) -> MoneyContent {
        let (lines, old) = debtLines()
        let own = lines.filter { isMine($0.debt) }
        let others = lines.filter { !isMine($0.debt) }
        return MoneyContent(
            own: own,
            summary: own.count > 1 ? summary(of: own, isOpen: isOwnOpen) : nil,
            clearTitle: others.contains { !$0.isDone } ? "Bạn không nợ ai" : "Không ai nợ ai",
            others: others,
            areOthersOpen: areOthersOpen,
            total: "\(MoneyText.text(amount: liveExpenses.map(\.amount).reduce(0, +))) đ",
            rows: old.sorted { $0.createdAt > $1.createdAt }.map { row(for: $0, isOpen: $0.id == openSettlementID) }
                + shownExpenses().map(row)
        )
    }

    // MARK: - Debts

    // Lần vừa trả giữ nguyên dòng nợ cũ. Không còn khớp dòng nào thì coi như đã trả từ trước
    private func debtLines() -> (lines: [MoneyContent.DebtLine], old: [Settlement]) {
        var fresh = settlements.filter { $0.createdAt >= enteredAt && $0.markedBy == me }
        while true {
            let freshIDs = Set(fresh.map(\.id))
            let old = settlements.filter { !freshIDs.contains($0.id) }
            let debts = ExpenseLedger(memberIDs: trip.members.map(\.id), expenses: liveExpenses, settlements: old).debts
            let matched = fresh.filter { item in
                debts.contains { $0 == Debt(from: item.from, to: item.to, cents: item.cents) }
            }
            guard matched.count < fresh.count else {
                return (debts.map { debt in line(for: debt, settlement: fresh.first { $0.from == debt.from && $0.to == debt.to }) }, old)
            }
            fresh = matched
        }
    }

    private func line(for debt: Debt, settlement: Settlement?) -> MoneyContent.DebtLine {
        let action = settlement != nil ? "Hoàn tác" : debt.to == me ? "Tôi nhận rồi" : debt.from == me ? "Tôi trả rồi" : "Đã trả rồi"
        return MoneyContent.DebtLine(
            debt: debt,
            title: title(from: debt.from, to: debt.to),
            amount: "\(MoneyText.text(cents: debt.cents)) đ",
            action: trip.canMark(from: debt.from, to: debt.to, userID: userID) ? action : nil,
            settlementID: settlement?.id
        )
    }

    private func summary(of own: [MoneyContent.DebtLine], isOpen: Bool) -> MoneyContent.Summary {
        let left = own.filter { !$0.isDone }
        let title = left.isEmpty
            ? "Không ai nợ ai"
            : left[0].debt.to == me ? "Bạn được nhận, từ \(left.count) người" : "Bạn cần trả, cho \(left.count) người"
        let cents = left.map(\.debt.cents).reduce(0, +)
        return MoneyContent.Summary(title: title, amount: "\(MoneyText.text(cents: cents)) đ", isOpen: isOpen)
    }

    private func isMine(_ debt: Debt) -> Bool {
        debt.from == me || debt.to == me
    }

    // MARK: - Rows

    private func shownExpenses() -> [Expense] {
        expenses
            .filter { $0.deletedAt.map { $0 >= enteredAt } ?? true }
            .sorted { $0.createdAt > $1.createdAt }
    }

    private func row(for expense: Expense) -> MoneyContent.Row {
        let isPartial = Set(expense.splitWith).isSubset(of: trip.activeMembers.map(\.id)) && expense.splitWith.count < trip.activeMembers.count
        return MoneyContent.Row(
            id: expense.id,
            kind: expense.deletedAt == nil ? .expense : .deletedExpense,
            title: expense.title,
            detail: expense.deletedAt != nil ? "Đã xoá" : "\(name(expense.paidBy)) trả\(isPartial ? ", chia \(expense.splitWith.count)" : "")",
            amount: MoneyText.text(amount: expense.amount)
        )
    }

    private func row(for settlement: Settlement, isOpen: Bool) -> MoneyContent.Row {
        MoneyContent.Row(
            id: settlement.id,
            kind: .settlement(isOpen: isOpen, canUndo: trip.canMark(from: settlement.from, to: settlement.to, userID: userID)),
            title: title(from: settlement.from, to: settlement.to),
            detail: "đã trả \(CalendarDay(date: settlement.createdAt, timeZone: trip.timeZone).shortText)",
            amount: MoneyText.text(cents: settlement.cents)
        )
    }

    // MARK: - Names

    private func title(from: UUID, to: UUID) -> String {
        "\(name(from)) trả \(to == me ? "bạn" : name(to))"
    }

    private func name(_ id: UUID) -> String {
        trip.name(ofMember: id, for: userID)
    }
}
