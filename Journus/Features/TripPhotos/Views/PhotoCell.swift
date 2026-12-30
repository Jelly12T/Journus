import UIKit

final class PhotoCell: UICollectionViewCell {

    static let reuseID = "PhotoCell"

    private let imageView = UIImageView()
    private let gradientView = GradientView()
    private let titleLabel = UILabel()
    private let timeLabel = UILabel()
    private let waitingButton = UIButton()
    private let playView = UIImageView(image: UIImage(systemName: "play.fill"))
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
    }

    // MARK: - Setup

    private func setUp() {
        contentView.backgroundColor = .chip
        contentView.clipsToBounds = true
        imageView.contentMode = .scaleAspectFill
        gradientView.configure(from: .black.withAlphaComponent(0), to: .black.withAlphaComponent(0.62))
        titleLabel.textColor = .white
        timeLabel.textColor = .white
        timeLabel.font = AppFont.mono(14)
        timeLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        playView.tintColor = .white
        playView.contentMode = .scaleAspectFit

        var waiting = UIButton.Configuration.capsule(
            title: "Chờ gửi",
            font: AppFont.semibold(14),
            foreground: .white,
            symbol: "clock"
        ).onGlass(.onPhoto)
        waiting.imagePadding = 5
        waiting.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 11)
        waitingButton.configuration = waiting
        waitingButton.isUserInteractionEnabled = false

        for view in [imageView, gradientView, titleLabel, timeLabel, waitingButton, playView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview(view)
        }
        NSLayoutConstraint.activate([
            imageView.topAnchor.constraint(equalTo: contentView.topAnchor),
            imageView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            imageView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            gradientView.heightAnchor.constraint(equalToConstant: 104),
            gradientView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            gradientView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            gradientView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            titleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            titleLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -13),
            timeLabel.leadingAnchor.constraint(greaterThanOrEqualTo: titleLabel.trailingAnchor, constant: 8),
            timeLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            timeLabel.firstBaselineAnchor.constraint(equalTo: titleLabel.firstBaselineAnchor),
            waitingButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            waitingButton.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            waitingButton.heightAnchor.constraint(equalToConstant: 30),
            playView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),
            playView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 16),
            playView.widthAnchor.constraint(equalToConstant: 20),
            playView.heightAnchor.constraint(equalToConstant: 20)
        ])
        isAccessibilityElement = true
        accessibilityTraits = .button
    }

    // MARK: - Content

    func configure(
        with photo: Photo,
        title: String?,
        time: String,
        loadImage: @escaping () async -> UIImage?
    ) {
        contentView.layer.cornerRadius = title == nil ? 22 : 34
        titleLabel.setTitle(title ?? "", size: 22, tracking: -0.02)
        timeLabel.text = time
        for view in [gradientView, titleLabel, timeLabel] {
            view.isHidden = title == nil
        }
        waitingButton.isHidden = !photo.isWaitingToSend
        playView.isHidden = photo.kind != .video
        accessibilityLabel = [photo.kind == .video ? "Video" : "Ảnh", title, time, photo.isWaitingToSend ? "chờ gửi" : nil, photo.caption]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")

        loadTask?.cancel()
        loadTask = Task { [weak self] in
            let image = await loadImage()
            guard !Task.isCancelled else { return }
            self?.imageView.image = image
        }
    }
}
