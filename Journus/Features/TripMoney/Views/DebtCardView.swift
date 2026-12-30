import UIKit

final class DebtCardView: UIView {

    var onMark: ((MoneyContent.DebtLine) -> Void)?
    var onToggle: (() -> Void)?

    private let stackView = UIStackView()

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        applyCardStyle(cornerRadius: 36)
        stackView.axis = .vertical
        stackView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stackView)
        NSLayoutConstraint.activate([
            stackView.topAnchor.constraint(equalTo: topAnchor, constant: 20),
            stackView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
            stackView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
            stackView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -20)
        ])
    }

    // MARK: - Content

    func configure(with content: MoneyContent) {
        stackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        if let summary = content.summary {
            showSummary(summary, lines: content.own)
        } else if let line = content.own.first {
            showSingle(line)
        } else {
            showClear(content.clearTitle)
        }
    }

    private func showSingle(_ line: MoneyContent.DebtLine) {
        let titleLabel = makeTitleLabel(line.title)
        let amountLabel = makeAmountLabel(line.amount)
        if line.isDone {
            titleLabel.strikeThrough()
            amountLabel.strikeThrough()
        }
        let button = UIButton(configuration: .debtAction(line, font: AppFont.semibold(17)))
        button.accessibilityLabel = "\(line.action ?? ""): \(line.title)"
        button.addAction(UIAction { [weak self] _ in self?.onMark?(line) }, for: .touchUpInside)
        button.heightAnchor.constraint(equalToConstant: 56).isActive = true
        [titleLabel, amountLabel, button].forEach(stackView.addArrangedSubview)
        stackView.setCustomSpacing(6, after: titleLabel)
        stackView.setCustomSpacing(20, after: amountLabel)
    }

    private func showSummary(_ summary: MoneyContent.Summary, lines: [MoneyContent.DebtLine]) {
        let titleLabel = makeTitleLabel(summary.title)
        let arrowView = UIImageView(image: UIImage(systemName: summary.isOpen ? "chevron.up" : "chevron.down"))
        arrowView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)
        arrowView.tintColor = .ink
        arrowView.setContentHuggingPriority(.required, for: .horizontal)
        let topRow = UIStackView(arrangedSubviews: [titleLabel, arrowView])
        topRow.alignment = .center
        let texts = UIStackView(arrangedSubviews: [topRow, makeAmountLabel(summary.amount)])
        texts.axis = .vertical
        texts.spacing = 6

        let control = TapView(content: texts)
        control.accessibilityLabel = "\(summary.title), \(summary.amount)"
        control.accessibilityValue = summary.isOpen ? "đang mở" : "đang đóng"
        control.addAction(UIAction { [weak self] _ in self?.onToggle?() }, for: .touchUpInside)
        stackView.addArrangedSubview(control)
        guard summary.isOpen else { return }
        stackView.setCustomSpacing(16, after: control)
        for line in lines {
            stackView.addArrangedSubview(DebtRowView(line: line) { [weak self] in self?.onMark?(line) })
        }
    }

    private func showClear(_ title: String) {
        let checkView = UIImageView(image: UIImage(systemName: "checkmark"))
        checkView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 18, weight: .bold)
        checkView.contentMode = .center
        checkView.tintColor = .onInk
        checkView.backgroundColor = .settled
        checkView.layer.cornerRadius = 22
        let label = UILabel()
        label.textColor = .ink
        label.numberOfLines = 0
        label.setTitle(title, size: 26, tracking: -0.03)
        let row = UIStackView(arrangedSubviews: [checkView, label])
        row.spacing = 12
        row.alignment = .center
        NSLayoutConstraint.activate([
            checkView.widthAnchor.constraint(equalToConstant: 44),
            checkView.heightAnchor.constraint(equalToConstant: 44)
        ])
        stackView.addArrangedSubview(row)
    }

    // MARK: - Labels

    private func makeTitleLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = AppFont.semibold(18)
        label.textColor = .ink
        label.numberOfLines = 0
        return label
    }

    private func makeAmountLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.textColor = .ink
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.6
        label.setTitle(text, font: AppFont.mono(40), tracking: -0.07)
        return label
    }
}

// MARK: - UIButton.Configuration

extension UIButton.Configuration {
    static func debtAction(_ line: MoneyContent.DebtLine, font: UIFont) -> UIButton.Configuration {
        let title = line.action ?? ""
        return line.isDone ? .softCapsule(title: title, font: font) : .capsule(title: title, font: font)
    }
}

// MARK: - UILabel

extension UILabel {
    func strikeThrough() {
        guard let attributedText else { return }
        let text = NSMutableAttributedString(attributedString: attributedText)
        text.addAttribute(.strikethroughStyle, value: NSUnderlineStyle.single.rawValue, range: NSRange(location: 0, length: text.length))
        self.attributedText = text
    }
}
