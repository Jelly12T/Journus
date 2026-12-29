import UIKit

final class WidgetStepView: UIStackView {

    init(number: Int, text: String, boldParts: [String]) {
        super.init(frame: .zero)
        spacing = 16
        alignment = .center

        let numberLabel = UILabel()
        numberLabel.text = "\(number)"
        numberLabel.font = AppFont.mono(16)
        numberLabel.textColor = .ink
        numberLabel.textAlignment = .center
        numberLabel.backgroundColor = .white
        numberLabel.layer.cornerRadius = 16
        numberLabel.clipsToBounds = true

        let attributed = NSMutableAttributedString(string: text, attributes: [.font: AppFont.regular(18)])
        for part in boldParts {
            attributed.addAttribute(.font, value: AppFont.bold(18), range: (text as NSString).range(of: part))
        }
        let textLabel = UILabel()
        textLabel.attributedText = attributed
        textLabel.textColor = .ink
        textLabel.numberOfLines = 0

        addArrangedSubview(numberLabel)
        addArrangedSubview(textLabel)
        NSLayoutConstraint.activate([
            numberLabel.widthAnchor.constraint(equalToConstant: 32),
            numberLabel.heightAnchor.constraint(equalToConstant: 32),
            heightAnchor.constraint(greaterThanOrEqualToConstant: 54)
        ])
    }

    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
