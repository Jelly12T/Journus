import UIKit

// Hàng số liệu ở cuối phim: ngày, nơi, km, ảnh
final class RecapStatsView: UIStackView {

    override init(frame: CGRect) {
        super.init(frame: frame)
        distribution = .equalSpacing
    }

    required init(coder: NSCoder) {
        super.init(coder: coder)
        distribution = .equalSpacing
    }

    func configure(with stats: [RecapScene.Stat]) {
        arrangedSubviews.forEach { $0.removeFromSuperview() }
        stats.map(makeColumn).forEach(addArrangedSubview)
    }

    private func makeColumn(_ stat: RecapScene.Stat) -> UIView {
        let valueLabel = UILabel()
        valueLabel.textColor = .ink
        valueLabel.setTitle(stat.value, size: 26, tracking: -0.03)
        let nameLabel = UILabel()
        nameLabel.text = stat.title
        nameLabel.font = AppFont.regular(14)
        nameLabel.textColor = .textSecondary
        let column = UIStackView(arrangedSubviews: [valueLabel, nameLabel])
        column.axis = .vertical
        column.spacing = 2
        column.isAccessibilityElement = true
        column.accessibilityLabel = "\(stat.value.replacingOccurrences(of: "~", with: "khoảng ")) \(stat.title)"
        return column
    }
}
