import UIKit

final class MoneyRowView: UIStackView {

    init(row: MoneyContent.Row, onTap: @escaping () -> Void, onUndo: @escaping () -> Void) {
        super.init(frame: .zero)
        axis = .vertical
        let texts = Self.makeTexts(of: row)
        switch row.kind {
        case .expense:
            addArrangedSubview(makeControl(texts, row: row, hint: "Chạm để xem", onTap: onTap))
        case .deletedExpense:
            texts.alpha = 0.6
            let line = UIStackView(arrangedSubviews: [texts, makeUndoButton(onUndo)])
            line.spacing = 12
            line.alignment = .center
            line.heightAnchor.constraint(greaterThanOrEqualToConstant: 72).isActive = true
            addArrangedSubview(line)
        case .settlement(let isOpen, let canUndo):
            let control = makeControl(texts, row: row, hint: canUndo ? "Chạm để hiện nút Hoàn tác" : nil, onTap: onTap)
            control.isEnabled = canUndo
            addArrangedSubview(control)
            guard isOpen, canUndo else { break }
            let line = UIStackView(arrangedSubviews: [makeUndoButton(onUndo), UIView()])
            line.isLayoutMarginsRelativeArrangement = true
            line.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: 16, trailing: 0)
            addArrangedSubview(line)
        }
        addTopLine()
    }

    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Parts

    private static func makeTexts(of row: MoneyContent.Row) -> UIStackView {
        var isSettlement = false
        if case .settlement = row.kind { isSettlement = true }
        let titleLabel = UILabel()
        titleLabel.text = row.title
        titleLabel.font = AppFont.semibold(17)
        titleLabel.textColor = isSettlement ? .settled : .ink
        titleLabel.numberOfLines = 0
        let detailLabel = UILabel()
        detailLabel.text = row.detail
        detailLabel.font = AppFont.regular(15)
        detailLabel.textColor = .textSecondary
        detailLabel.numberOfLines = 0
        let amountLabel = UILabel()
        amountLabel.textColor = isSettlement ? .settled : .ink
        amountLabel.setTitle(row.amount, font: AppFont.mono(16), tracking: -0.02)
        amountLabel.setContentHuggingPriority(.required, for: .horizontal)
        amountLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        let left = UIStackView(arrangedSubviews: [titleLabel, detailLabel])
        left.axis = .vertical
        left.spacing = 4
        let texts = UIStackView(arrangedSubviews: [left, amountLabel])
        texts.spacing = 12
        texts.alignment = .center
        return texts
    }

    private func makeControl(_ texts: UIView, row: MoneyContent.Row, hint: String?, onTap: @escaping () -> Void) -> UIControl {
        let control = TapView(content: texts)
        control.addAction(UIAction { _ in onTap() }, for: .touchUpInside)
        control.accessibilityLabel = "\(row.title), \(row.amount) đồng, \(row.detail)"
        control.accessibilityHint = hint
        control.heightAnchor.constraint(greaterThanOrEqualToConstant: 72).isActive = true
        return control
    }

    private func makeUndoButton(_ onUndo: @escaping () -> Void) -> UIButton {
        var configuration = UIButton.Configuration.softCapsule(title: "Hoàn tác", font: AppFont.semibold(15))
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 18, bottom: 0, trailing: 18)
        let button = UIButton(configuration: configuration)
        button.addAction(UIAction { _ in onUndo() }, for: .touchUpInside)
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        button.heightAnchor.constraint(equalToConstant: 44).isActive = true
        return button
    }
}
