import UIKit

final class DebtRowView: UIStackView {

    init(line: MoneyContent.DebtLine, onMark: @escaping () -> Void) {
        super.init(frame: .zero)
        spacing = 12
        alignment = .center

        let titleLabel = UILabel()
        titleLabel.text = line.title
        titleLabel.font = line.action == nil ? AppFont.regular(16) : AppFont.semibold(16)
        titleLabel.textColor = .ink
        titleLabel.numberOfLines = 0
        if line.isDone { titleLabel.strikeThrough() }
        let amountLabel = UILabel()
        amountLabel.text = line.amount
        amountLabel.font = AppFont.mono(15)
        amountLabel.textColor = line.action == nil ? .ink : .textSecondary
        guard let action = line.action else {
            amountLabel.setContentHuggingPriority(.required, for: .horizontal)
            amountLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
            addArrangedSubview(titleLabel)
            addArrangedSubview(amountLabel)
            isLayoutMarginsRelativeArrangement = true
            directionalLayoutMargins = NSDirectionalEdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0)
            return
        }
        let texts = UIStackView(arrangedSubviews: [titleLabel, amountLabel])
        texts.axis = .vertical
        texts.spacing = 4
        addArrangedSubview(texts)

        var configuration = UIButton.Configuration.debtAction(line, font: AppFont.semibold(15))
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16)
        let button = UIButton(configuration: configuration)
        button.accessibilityLabel = "\(action): \(line.title)"
        button.addAction(UIAction { _ in onMark() }, for: .touchUpInside)
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        button.heightAnchor.constraint(equalToConstant: 44).isActive = true
        addArrangedSubview(button)
        heightAnchor.constraint(greaterThanOrEqualToConstant: 64).isActive = true
        addTopLine()
    }

    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
