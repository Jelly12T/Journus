import Foundation

enum MoneyText {

    private static let locale = Locale(identifier: "vi_VN")

    static func text(amount: Int) -> String {
        amount.formatted(.number.locale(locale))
    }

    // Số chẵn thì bỏ phần lẻ
    static func text(cents: Int) -> String {
        let digits = cents.isMultiple(of: 100) ? 0 : 2
        return (Decimal(cents) / 100).formatted(.number.precision(.fractionLength(digits)).locale(locale))
    }
}
