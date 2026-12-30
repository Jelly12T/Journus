import Foundation

struct Debt: Hashable {
    let from: UUID
    let to: UUID
    // Đơn vị một phần trăm đồng
    let cents: Int
}

// MARK: - ExpenseLedger

// Mọi phép tính dùng số nguyên, đơn vị một phần trăm đồng
struct ExpenseLedger {

    // Dưới 1 đồng thì coi là hết nợ
    private static let minimumDebt = 100

    // Theo thứ tự vào nhóm, để máy nào cũng ra cùng kết quả
    let memberIDs: [UUID]
    let expenses: [Expense]
    let settlements: [Settlement]

    // MARK: - Share

    static func share(of amount: Int, among count: Int) -> Int {
        guard count > 0 else { return 0 }
        return (amount * 200 + count) / (count * 2)
    }

    // MARK: - Balances

    // Dương là được nhận lại, âm là cần trả
    var balances: [UUID: Int] {
        var balances = Dictionary(uniqueKeysWithValues: memberIDs.map { ($0, 0) })
        for expense in expenses {
            let share = Self.share(of: expense.amount, among: expense.splitWith.count)
            // Ghi đúng tổng các phần đã làm tròn thì sổ luôn khớp
            balances[expense.paidBy, default: 0] += share * expense.splitWith.count
            for id in expense.splitWith {
                balances[id, default: 0] -= share
            }
        }
        for settlement in settlements {
            balances[settlement.from, default: 0] += settlement.cents
            balances[settlement.to, default: 0] -= settlement.cents
        }
        return balances
    }

    // MARK: - Debts

    // Người thiếu nhiều nhất trả cho người được nhận nhiều nhất, lặp tới khi hết nợ
    var debts: [Debt] {
        var left = memberIDs.map { [balances] in balances[$0] ?? 0 }
        var debts: [Debt] = []
        while let most = left.max(), let least = left.min(), most > 0, least < 0,
              let to = left.firstIndex(of: most), let from = left.firstIndex(of: least) {
            let cents = min(most, -least)
            left[to] -= cents
            left[from] += cents
            if cents >= Self.minimumDebt {
                debts.append(Debt(from: memberIDs[from], to: memberIDs[to], cents: cents))
            }
        }
        return debts
    }
}
