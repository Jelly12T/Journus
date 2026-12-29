import UIKit

final class WidgetStepView: UIView {

    private let numberLabel = UILabel()
    private let textLabel = UILabel()
    private let divider = CAShapeLayer()

    init(number: Int, text: String, boldParts: [String], showsDivider: Bool) {
        super.init(frame: .zero)

        numberLabel.text = "\(number)"
        numberLabel.font = AppFont.handwriting(32)
        numberLabel.textColor = .brand
        numberLabel.textAlignment = .center

        let attributed = NSMutableAttributedString(string: text, attributes: [.font: AppFont.medium(16)])
        for part in boldParts {
            attributed.addAttribute(.font, value: AppFont.heavy(16), range: (text as NSString).range(of: part))
        }
        textLabel.attributedText = attributed
        textLabel.textColor = .ink
        textLabel.numberOfLines = 0

        divider.strokeColor = UIColor.border.cgColor
        divider.lineWidth = 1
        divider.lineDashPattern = [4, 3]
        divider.isHidden = !showsDivider
        layer.addSublayer(divider)
        setUpLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Layout

    private func setUpLayout() {
        let stack = UIStackView(arrangedSubviews: [numberLabel, textLabel])
        stack.spacing = 14
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            numberLabel.widthAnchor.constraint(equalToConstant: 22),
            heightAnchor.constraint(greaterThanOrEqualToConstant: 50),
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let path = UIBezierPath()
        path.move(to: CGPoint(x: 0, y: bounds.maxY - 0.5))
        path.addLine(to: CGPoint(x: bounds.maxX, y: bounds.maxY - 0.5))
        divider.path = path.cgPath
    }
}
