import UIKit

final class PhotoPageCell: UICollectionViewCell {

    static let reuseID = "PhotoPageCell"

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
        clipsToBounds = true
        contentView.backgroundColor = .chip
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        playerView.isHidden = true
        gradientView.configure(from: .black.withAlphaComponent(0), to: .black.withAlphaComponent(0.5))
        stampLabel.font = AppFont.mono(16)
        stampLabel.textColor = .stamp
        for view in [imageView, playerView, gradientView, stampLabel] {
            view.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview(view)
        }
        for view in [imageView, playerView] {
            NSLayoutConstraint.activate([
                view.topAnchor.constraint(equalTo: contentView.topAnchor),
                view.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
                view.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
                view.trailingAnchor.constraint(equalTo: contentView.trailingAnchor)
            ])
        }
        NSLayoutConstraint.activate([
            gradientView.heightAnchor.constraint(equalToConstant: 96),
            gradientView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            gradientView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            gradientView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            stampLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -18),
            stampLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -14)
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
