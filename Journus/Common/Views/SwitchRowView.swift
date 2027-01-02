import UIKit

final class SwitchRowView: UIView {

    private let titleLabel = UILabel()
    private let hintLabel = UILabel()
    private let control = UISwitch()
    private var onChange: ((Bool) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUp()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUp()
    }

    // MARK: - Setup

    private func setUp() {
        backgroundColor = .clear
        titleLabel.font = AppFont.semibold(17)
        titleLabel.textColor = .ink
        titleLabel.numberOfLines = 0
        hintLabel.font = AppFont.regular(15)
        hintLabel.textColor = .textSecondary
        hintLabel.numberOfLines = 0
        control.applyInkStyle()
        control.setContentHuggingPriority(.required, for: .horizontal)
        control.setContentCompressionResistancePriority(.required, for: .horizontal)
        control.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            control.updateThumb()
            onChange?(control.isOn)
        }, for: .valueChanged)

        let texts = UIStackView(arrangedSubviews: [titleLabel, hintLabel])
        texts.axis = .vertical
        texts.spacing = 2
        for view in [texts, control] {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
        }
        let heightConstraint = heightAnchor.constraint(equalToConstant: 72)
        heightConstraint.priority = .defaultLow
        NSLayoutConstraint.activate([
            heightConstraint,
            heightAnchor.constraint(greaterThanOrEqualToConstant: 72),
            texts.centerYAnchor.constraint(equalTo: centerYAnchor),
            texts.topAnchor.constraint(greaterThanOrEqualTo: topAnchor, constant: 12),
            texts.leadingAnchor.constraint(equalTo: leadingAnchor),
            control.leadingAnchor.constraint(equalTo: texts.trailingAnchor, constant: 14),
            control.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -2),
            control.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    // MARK: - Content

    func configure(title: String, hint: String, isOn: Bool, onChange: @escaping (Bool) -> Void) {
        titleLabel.text = title
        hintLabel.text = hint
        control.isOn = isOn
        control.accessibilityLabel = title
        control.accessibilityHint = hint
        control.updateThumb()
        self.onChange = onChange
    }

    func updateThumb() {
        control.updateThumb()
    }
}
