import UIKit

final class TripThumbnailView: UIControl {

    var onTap: (() -> Void)?
    var onHold: (() -> Void)?

    private let size: CGFloat = 136

    init(item: HomeViewModel.Item) {
        super.init(frame: .zero)
        let card = card(for: item)
        card.backgroundColor = .white
        card.layer.cornerRadius = 20
        card.clipsToBounds = true
        card.heightAnchor.constraint(equalToConstant: size).isActive = true

        let nameLabel = UILabel()
        nameLabel.text = item.trip.name
        nameLabel.font = AppFont.semibold(16)
        nameLabel.textColor = .ink

        let dateLabel = UILabel()
        dateLabel.text = item.trip.dates.map { "Tháng \($0.start.month)" } ?? "Chưa chốt ngày"
        dateLabel.font = AppFont.regular(14)
        dateLabel.textColor = .textSecondary

        let stack = UIStackView(arrangedSubviews: [card, nameLabel, dateLabel])
        stack.axis = .vertical
        stack.setCustomSpacing(9, after: card)
        stack.isUserInteractionEnabled = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: size),
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])

        addAction(UIAction { [weak self] _ in self?.onTap?() }, for: .touchUpInside)
        addGestureRecognizer(HoldGesture { [weak self] in self?.onHold?() })
        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = "\(item.trip.name), \(item.phase.title)"
        accessibilityCustomActions = [UIAccessibilityCustomAction(name: item.exitTitle) { [weak self] _ in
            self?.onHold?()
            return true
        }]
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Card

    private func card(for item: HomeViewModel.Item) -> UIView {
        if let cover = item.cover {
            let imageView = UIImageView(image: cover.image)
            imageView.contentMode = .scaleAspectFill
            return imageView
        }

        let numberLabel = UILabel()
        numberLabel.textColor = .ink
        let captionLabel = UILabel()
        captionLabel.font = AppFont.regular(14)
        captionLabel.textColor = .textSecondary
        if case .upcoming(let daysLeft) = item.phase {
            numberLabel.setTitle("\(daysLeft)", font: AppFont.mono(46), tracking: -0.06)
            numberLabel.adjustsFontSizeToFitWidth = true
            captionLabel.text = "ngày nữa"
        } else {
            captionLabel.text = item.phase == .idea ? "Ý tưởng" : item.phase.title
        }

        let card = UIView()
        let stack = UIStackView(arrangedSubviews: [numberLabel, captionLabel])
        stack.axis = .vertical
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -14)
        ])
        return card
    }
}
