import Foundation
import Testing
@testable import Journus

struct MoneyBuilderTests {

    private let trip: Trip
    private let me: UUID
    private let minh: UUID
    private let tuan: UUID
    private let enteredAt = Date()

    init() {
        let members = [
            Member(userID: "me", displayName: "Thanh", role: .owner),
            Member(userID: "minh", displayName: "Minh"),
            Member(userID: nil, displayName: "Tuấn")
        ]
        trip = Trip(name: "Đà Lạt", dates: nil, members: members)
        (me, minh, tuan) = (members[0].id, members[1].id, members[2].id)
    }

    private func content(_ expenses: [Expense], _ settlements: [Settlement] = [], userID: String = "me") -> MoneyContent {
        MoneyBuilder(trip: trip, userID: userID, expenses: expenses, settlements: settlements, enteredAt: enteredAt)
            .content(isOwnOpen: false, areOthersOpen: false, openSettlementID: nil)
    }

    private func expense(_ amount: Int, by payer: UUID) -> Expense {
        Expense(tripID: trip.id, title: "Lẩu", amount: amount, paidBy: payer, splitWith: [me, minh, tuan], createdBy: payer)
    }

    private func settlement(_ debt: Debt, secondsFromEnter: TimeInterval) -> Settlement {
        Settlement(tripID: trip.id, debt: debt, markedBy: me, createdAt: enteredAt.addingTimeInterval(secondsFromEnter))
    }

    // MARK: - Settlements

    @Test func freshSettlementStaysInPlace() throws {
        let expenses = [expense(300_000, by: minh)]
        let debt = try #require(content(expenses).own.first?.debt)
        let after = content(expenses, [settlement(debt, secondsFromEnter: 1)])
        #expect(after.own.first?.isDone == true)
        #expect(after.own.first?.action == "Hoàn tác")
        #expect(after.rows.count == 1)
    }

    @Test func oldSettlementBecomesRow() throws {
        let expenses = [expense(300_000, by: minh)]
        let debt = try #require(content(expenses).own.first?.debt)
        let after = content(expenses, [settlement(debt, secondsFromEnter: -1)])
        #expect(after.own.isEmpty)
        #expect(after.rows.first?.title == "Bạn trả Minh")
    }

    // Vừa trả xong mà sổ đổi thì chỉ hiện phần nợ mới
    @Test func changedLedgerShowsOnlyNewDebt() throws {
        let first = expense(300_000, by: minh)
        let debt = try #require(content([first]).own.first?.debt)
        let after = content([first, expense(90_000, by: minh)], [settlement(debt, secondsFromEnter: 1)])
        #expect(after.own.map(\.debt) == [Debt(from: me, to: minh, cents: 3_000_000)])
        #expect(after.own.first?.isDone == false)
    }

    // MARK: - Rights

    @Test func onlyDebtsOfMineOrOfPendingMembersCanBeMarked() {
        let others = content([expense(300_000, by: minh)]).others
        #expect(others.map(\.action) == ["Đã trả rồi"])
        let seenByMinh = content([expense(300_000, by: minh)], userID: "minh")
        #expect(seenByMinh.own.map(\.action) == ["Tôi nhận rồi", "Tôi nhận rồi"])
    }

    @Test func onlyOwnerAuthorOrPayerCanEdit() {
        let mine = expense(300_000, by: me)
        #expect(trip.canEdit(mine, userID: "me"))
        #expect(!trip.canEdit(mine, userID: "minh"))
        #expect(trip.canEdit(expense(300_000, by: minh), userID: "me"))
        #expect(trip.canEdit(expense(300_000, by: minh), userID: "minh"))
    }

    // MARK: - Deleted

    @Test func deletedExpenseShowsUntilLeavingTab() {
        var deleted = expense(300_000, by: minh)
        deleted.deletedAt = enteredAt.addingTimeInterval(1)
        #expect(content([deleted]).rows.map(\.detail) == ["Đã xoá"])
        #expect(content([deleted]).own.isEmpty)
        deleted.deletedAt = enteredAt.addingTimeInterval(-1)
        #expect(content([deleted]).isEmpty)
    }
}
