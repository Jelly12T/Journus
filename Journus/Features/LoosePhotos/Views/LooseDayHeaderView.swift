import UIKit

final class LooseDayHeaderView: UICollectionReusableView {

    static let reuseID = "LooseDayHeaderView"

    private let titleLabel = UILabel()
    private let button = UIButton()
    private var onTap: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUp()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Setup

    private func setUp() {
        titleLabel.textColor = .ink
        titleLabel.accessibilityTraits = .header
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        button.addAction(UIAction { [weak self] _ in self?.onTap?() }, for: .touchUpInside)
        for view in [titleLabel, button] {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
        }
        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            titleLabel.centerYAnchor.constraint(equalTo: button.centerYAnchor),
            button.leadingAnchor.constraint(greaterThanOrEqualTo: titleLabel.trailingAnchor, constant: 8),
            button.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -2),
            button.topAnchor.constraint(equalTo: topAnchor),
            button.heightAnchor.constraint(equalToConstant: 44)
        ])
    }

    // MARK: - Content

    func configure(title: String, onTap: @escaping () -> Void) {
        titleLabel.setTitle(title, size: 20, tracking: -0.02)
        self.onTap = onTap
    }

    func showSelected(_ isSelected: Bool) {
        let title = isSelected ? "Bỏ chọn" : "Chọn cả ngày"
        var configuration = UIButton.Configuration.text(title, font: AppFont.semibold(15), foreground: .textMuted)
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 10, bottom: 0, trailing: 10)
        button.configuration = configuration
        button.accessibilityLabel = [title, titleLabel.text].compactMap { $0 }.joined(separator: " ")
    }
}
