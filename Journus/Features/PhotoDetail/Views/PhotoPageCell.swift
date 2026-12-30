import UIKit

final class PhotoPageCell: UICollectionViewCell {

    static let reuseID = "PhotoPageCell"

    private let cardView = UIView()
    private let imageView = UIImageView()
    private let playerView = LoopingPlayerView()
    private let gradientView = GradientView()
    private let stampLabel = UILabel()
    private var videoURL: URL?
    private var loadTask: Task<Void, Never>?

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUp()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        loadTask?.cancel()
        imageView.image = nil
        stop()
    }

    // MARK: - Setup

    private func setUp() {
        cardView.backgroundColor = .chip
        cardView.layer.cornerRadius = 40
        cardView.clipsToBounds = true
        cardView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(cardView)
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        playerView.isHidden = true
        gradientView.configure(from: .black.withAlphaComponent(0), to: .black.withAlphaComponent(0.78), end: 0.8)
        stampLabel.font = AppFont.mono(16)
        stampLabel.textColor = .stamp
        for view in [imageView, playerView, gradientView, stampLabel] {
            view.translatesAutoresizingMaskIntoConstraints = false
            cardView.addSubview(view)
        }
        for view in [imageView, playerView] {
            NSLayoutConstraint.activate([
                view.topAnchor.constraint(equalTo: cardView.topAnchor),
                view.bottomAnchor.constraint(equalTo: cardView.bottomAnchor),
                view.leadingAnchor.constraint(equalTo: cardView.leadingAnchor),
                view.trailingAnchor.constraint(equalTo: cardView.trailingAnchor)
            ])
        }
        NSLayoutConstraint.activate([
            cardView.topAnchor.constraint(equalTo: contentView.topAnchor),
            cardView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            cardView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            cardView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),
            gradientView.heightAnchor.constraint(equalToConstant: 120),
            gradientView.bottomAnchor.constraint(equalTo: cardView.bottomAnchor),
            gradientView.leadingAnchor.constraint(equalTo: cardView.leadingAnchor),
            gradientView.trailingAnchor.constraint(equalTo: cardView.trailingAnchor),
            stampLabel.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -20),
            stampLabel.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -18)
        ])
        isAccessibilityElement = true
        accessibilityTraits = .image
    }

    // MARK: - Content

    func configure(with photo: Photo, videoURL: URL?, loadImage: @escaping () async -> UIImage?) {
        self.videoURL = videoURL
        stampLabel.text = photo.stampText
        accessibilityLabel = "\(photo.kind == .video ? "Video" : "Ảnh") chụp lúc \(photo.stampText)"
        loadTask?.cancel()
        loadTask = Task { [weak self] in
            let image = await loadImage()
            guard !Task.isCancelled else { return }
            self?.imageView.image = image
        }
    }

    func play() {
        guard let videoURL else { return }
        playerView.isHidden = false
        playerView.play(videoURL)
    }

    func stop() {
        playerView.stop()
        playerView.isHidden = true
    }
}
