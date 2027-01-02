import UIKit

final class FeaturedTripView: UIControl {

    var onTap: (() -> Void)?
    var onHold: (() -> Void)?

    private let imageView = UIImageView()
    private let gradientView = GradientView()
    private var gradientTopConstraint: NSLayoutConstraint?
    private let badgeButton = UIButton()
    private let nameLabel = UILabel()
    private let subtitleLabel = UILabel()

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
        applyCardStyle(cornerRadius: 40)
        clipsToBounds = true
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        badgeButton.isUserInteractionEnabled = false
        nameLabel.numberOfLines = 2
        subtitleLabel.font = AppFont.regular(16)

        let texts = UIStackView(arrangedSubviews: [nameLabel, subtitleLabel])
        texts.axis = .vertical
        texts.spacing = 6
        texts.isUserInteractionEnabled = false
        for view in [imageView, gradientView, badgeButton, texts] {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
        }
        gradientTopConstraint = gradientView.topAnchor.constraint(equalTo: texts.topAnchor, constant: -90)
        gradientTopConstraint?.isActive = true
        NSLayoutConstraint.activate([
            imageView.topAnchor.constraint(equalTo: topAnchor),
            imageView.bottomAnchor.constraint(equalTo: bottomAnchor),
            imageView.leadingAnchor.constraint(equalTo: leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: trailingAnchor),
            gradientView.bottomAnchor.constraint(equalTo: bottomAnchor),
            gradientView.leadingAnchor.constraint(equalTo: leadingAnchor),
            gradientView.trailingAnchor.constraint(equalTo: trailingAnchor),
            badgeButton.topAnchor.constraint(equalTo: topAnchor, constant: 16),
            badgeButton.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            badgeButton.heightAnchor.constraint(equalToConstant: 34),
            texts.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
            texts.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
            texts.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -20)
        ])

        addAction(UIAction { [weak self] _ in self?.onTap?() }, for: .touchUpInside)
        addGestureRecognizer(HoldGesture { [weak self] in self?.onHold?() })
        isAccessibilityElement = true
        accessibilityTraits = .button
    }

    // MARK: - Content

    func configure(with item: HomeViewModel.Item) {
        let hasCover = item.cover != nil
        imageView.image = item.cover
        gradientView.isHidden = !hasCover
        let isOngoing = item.phase.isOngoing
        gradientTopConstraint?.constant = isOngoing ? -90 : -110
        gradientView.configure(
            from: .black.withAlphaComponent(0),
            to: .black.withAlphaComponent(isOngoing ? 0.6 : 0.72),
            end: isOngoing ? 1 : 0.7
        )
        layer.borderWidth = hasCover ? 0 : 1
        nameLabel.textColor = hasCover ? .white : .ink
        subtitleLabel.textColor = hasCover ? .white : .textSecondary
        nameLabel.setTitle(item.trip.name, size: 38)
        subtitleLabel.text = item.subtitle

        var badge = UIButton.Configuration.capsule(
            title: item.phase.title,
            font: AppFont.semibold(14),
            foreground: .white
        ).onGlass(.onPhoto)
        badge.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 11, bottom: 0, trailing: 13)
        if item.phase.isOngoing {
            badge.image = UIImage(systemName: "circle.fill")?.withTintColor(.brand, renderingMode: .alwaysOriginal)
            badge.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 8)
        }
        badgeButton.configuration = badge

        accessibilityLabel = [item.trip.name, item.phase.title, item.subtitle].joined(separator: ", ")
        accessibilityCustomActions = [UIAccessibilityCustomAction(name: item.exitTitle) { [weak self] _ in
            self?.onHold?()
            return true
        }]
    }
}
