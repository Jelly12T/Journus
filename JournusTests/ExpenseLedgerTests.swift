import Foundation
import Testing
@testable import Journus

struct ExpenseLedgerTests {

    private let tripID = UUID()
    private let me = UUID()
    private let minh = UUID()
    private let ha = UUID()
    private let tuan = UUID()

    private var everyone: [UUID] { [me, minh, ha, tuan] }

    private func expense(_ amount: Int, by payer: UUID, for people: [UUID]? = nil) -> Expense {
        Expense(tripID: tripID, title: "", amount: amount, paidBy: payer, splitWith: people ?? everyone, createdBy: payer)
    }

    private func ledger(_ expenses: [Expense], _ settlements: [Settlement] = [], members: [UUID]? = nil) -> ExpenseLedger {
        ExpenseLedger(memberIDs: members ?? everyone, expenses: expenses, settlements: settlements)
    }

    // Ví dụ 6.200.000 đ trong tài liệu nghiệp vụ
    private var sample: [Expense] {
        [
            expense(1_240_000, by: me),
            expense(120_000, by: ha, for: [me, minh, ha]),
            expense(1_040_000, by: ha),
            expense(600_000, by: tuan),
            expense(3_200_000, by: minh)
        ]
    }

    // MARK: - Balances

    @Test func sampleTripMatchesDocument() {
        let ledger = ledger(sample)
        #expect(ledger.balances == [
            minh: 164_000_000, me: -32_000_000, ha: -40_000_000, tuan: -92_000_000
        ])
        #expect(ledger.debts == [
            Debt(from: tuan, to: minh, cents: 92_000_000),
            Debt(from: ha, to: minh, cents: 40_000_000),
            Debt(from: me, to: minh, cents: 32_000_000)
        ])
    }

    @Test func unevenSplitKeepsLedgerBalanced() {
        let balances = ledger([expense(100_000, by: me, for: [me, minh, ha])]).balances
        #expect(balances[me] == 6_666_666)
        #expect(balances[minh] == -3_333_333)
        #expect(balances.values.reduce(0, +) == 0)
    }

    @Test(arguments: [1, 7, 99_999, 100_001, 999_999_999], 1...7)
    func balancesAlwaysSumToZero(amount: Int, count: Int) {
        let members = (0..<count).map { _ in UUID() }
        let expenses = members.map { expense(amount, by: $0, for: members) } + [expense(amount, by: members[0], for: [members[count - 1]])]
        #expect(ledger(expenses, members: members).balances.values.reduce(0, +) == 0)
    }

    @Test func payerCanStayOutOfSplit() {
        #expect(ledger([expense(90_000, by: me, for: [minh])]).debts == [Debt(from: minh, to: me, cents: 9_000_000)])
    }

    // MARK: - Debts

    @Test func equalDebtsFollowJoinOrder() {
        let debts = ledger([expense(400_000, by: tuan)]).debts
        #expect(debts.map(\.from) == [me, minh, ha])
    }

    @Test func settlingClearsDebtAndUndoBringsItBack() throws {
        let debt = try #require(ledger(sample).debts.last)
        let settlement = Settlement(tripID: tripID, debt: debt, markedBy: me)
        #expect(!ledger(sample, [settlement]).debts.contains { $0.from == me })
        #expect(ledger(sample, []).debts.contains(debt))
    }

    @Test func settlingEveryDebtLeavesNone() {
        let expenses = sample + [expense(100_000, by: tuan, for: [me, minh, ha])]
        let settlements = ledger(expenses).debts.map { Settlement(tripID: tripID, debt: $0, markedBy: me) }
        #expect(ledger(expenses, settlements).debts.isEmpty)
    }

    @Test func debtsUnderOneDongAreIgnored() {
        #expect(ledger([expense(1, by: me)]).debts.isEmpty)
    }

    // MARK: - Texts

    @Test func moneyShowsCentsOnlyWhenNeeded() {
        #expect(MoneyText.text(cents: 32_000_000) == "320.000")
        #expect(MoneyText.text(cents: 3_333_333) == "33.333,33")
        #expect(MoneyText.text(amount: 1_240_000) == "1.240.000")
        #expect(MoneyText.text(amount: 1_000) == "1.000")
    }
}
