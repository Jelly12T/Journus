import UIKit

final class LinkRowView: UIControl {

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.6 : 1 }
    }

    init(title: String, detail: String?, onTap: @escaping () -> Void) {
        super.init(frame: .zero)
        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = AppFont.semibold(17)
        titleLabel.textColor = .ink
        titleLabel.setContentHuggingPriority(.required, for: .horizontal)
        titleLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        let detailLabel = UILabel()
        detailLabel.text = detail
        detailLabel.font = AppFont.regular(15)
        detailLabel.textColor = .textSecondary
        detailLabel.textAlignment = .right

        let arrowView = UIImageView(image: UIImage(systemName: "chevron.right"))
        arrowView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold)
        arrowView.tintColor = .textSecondary
        arrowView.setContentHuggingPriority(.required, for: .horizontal)
        arrowView.setContentCompressionResistancePriority(.required, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [titleLabel, detailLabel, arrowView])
        row.spacing = 8
        row.alignment = .center
        row.isUserInteractionEnabled = false
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)
        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: 58),
            row.leadingAnchor.constraint(equalTo: leadingAnchor),
            row.trailingAnchor.constraint(equalTo: trailingAnchor),
            row.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
        addAction(UIAction { _ in onTap() }, for: .touchUpInside)
        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = [title, detail].compactMap { $0 }.joined(separator: ", ")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
