import UIKit

final class RecapBannerView: UIControl {

    private let photoStackView = UIStackView()
    private let gradientView = GradientView()
    private let titleLabel = UILabel()
    private let durationLabel = UILabel()
    private let playView = UIImageView(image: UIImage(systemName: "play.fill"))
    private let playSize: CGFloat = 56
    private var photoIDs: [UUID] = []
    private var loadTasks: [Task<Void, Never>] = []

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.6 : 1 }
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUp()
    }

    deinit {
        loadTasks.forEach { $0.cancel() }
    }

    // MARK: - Setup

    private func setUp() {
        backgroundColor = .card
        layer.cornerRadius = 34
        clipsToBounds = true
        photoStackView.spacing = 3
        photoStackView.isUserInteractionEnabled = false
        gradientView.configure([
            (.black.withAlphaComponent(0), 0.3),
            (.black.withAlphaComponent(0.74), 1)
        ])
        titleLabel.textColor = .white
        titleLabel.setTitle("Xem hồi ức", size: 26, tracking: -0.03)
        durationLabel.textColor = .white
        durationLabel.font = AppFont.regular(15)
        durationLabel.text = "\(Int(AppDefaults.recapDuration)) giây"
        playView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 20, weight: .semibold)
        playView.contentMode = .center
        playView.tintColor = .onInk
        playView.backgroundColor = .ink
        playView.layer.cornerRadius = playSize / 2

        let texts = UIStackView(arrangedSubviews: [titleLabel, durationLabel])
        texts.axis = .vertical
        texts.isUserInteractionEnabled = false
        for view in [photoStackView, gradientView, texts, playView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
        }
        for view in [photoStackView, gradientView] {
            NSLayoutConstraint.activate([
                view.topAnchor.constraint(equalTo: topAnchor),
                view.bottomAnchor.constraint(equalTo: bottomAnchor),
                view.leadingAnchor.constraint(equalTo: leadingAnchor),
                view.trailingAnchor.constraint(equalTo: trailingAnchor)
            ])
        }
        NSLayoutConstraint.activate([
            texts.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
            texts.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -17),
            playView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            playView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -16),
            playView.widthAnchor.constraint(equalToConstant: playSize),
            playView.heightAnchor.constraint(equalToConstant: playSize)
        ])
        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = "Xem hồi ức"
    }

    // MARK: - Content

    func configure(with photos: [Photo], loadImage: @escaping (Photo) async -> UIImage?) {
        guard photos.map(\.id) != photoIDs else { return }
        photoIDs = photos.map(\.id)
        loadTasks.forEach { $0.cancel() }
        loadTasks = []
        photoStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for photo in photos {
            let imageView = StripImageView()
            photoStackView.addArrangedSubview(imageView)
            loadTasks.append(Task { [weak imageView] in
                let image = await loadImage(photo)
                guard !Task.isCancelled else { return }
                imageView?.image = image
            })
        }
        guard let first = photoStackView.arrangedSubviews.first else { return }
        let others = photoStackView.arrangedSubviews.dropFirst()
        for view in others {
            if view === others.first {
                // Ảnh đầu rộng gấp 1,7 các ảnh sau
                first.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 1.7).isActive = true
            } else if let second = others.first {
                view.widthAnchor.constraint(equalTo: second.widthAnchor).isActive = true
            }
        }
    }
}
