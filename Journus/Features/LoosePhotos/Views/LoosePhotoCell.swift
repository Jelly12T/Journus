import UIKit

final class LoosePhotoCell: UICollectionViewCell {

    static let reuseID = "LoosePhotoCell"

    private let imageView = UIImageView()
    private let checkView = UIImageView()
    private let playView = UIImageView(image: UIImage(systemName: "play.fill"))
    private let checkSize: CGFloat = 28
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
        contentView.backgroundColor = .card
        contentView.layer.cornerRadius = 22
        contentView.clipsToBounds = true
        imageView.contentMode = .scaleAspectFill
        checkView.contentMode = .center
        checkView.tintColor = .onInk
        checkView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 13, weight: .bold)
        checkView.layer.cornerRadius = checkSize / 2
        checkView.layer.borderWidth = 2
        checkView.layer.borderColor = UIColor.white.cgColor
        playView.tintColor = .white
        playView.contentMode = .scaleAspectFit
        for view in [imageView, checkView, playView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview(view)
        }
        NSLayoutConstraint.activate([
            imageView.topAnchor.constraint(equalTo: contentView.topAnchor),
            imageView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            imageView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            checkView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8),
            checkView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -8),
            checkView.widthAnchor.constraint(equalToConstant: checkSize),
            checkView.heightAnchor.constraint(equalToConstant: checkSize),
            playView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            playView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -12),
            playView.widthAnchor.constraint(equalToConstant: 16),
            playView.heightAnchor.constraint(equalToConstant: 16)
        ])
        isAccessibilityElement = true
    }

    // MARK: - Content

    func configure(with photo: Photo, time: String, loadImage: @escaping () async -> UIImage?) {
        playView.isHidden = photo.kind != .video
        accessibilityLabel = "\(photo.kind == .video ? "Video" : "Ảnh"), \(time)"
        loadTask?.cancel()
        loadTask = Task { [weak self] in
            let image = await loadImage()
            guard !Task.isCancelled else { return }
            self?.imageView.image = image
        }
    }

    func showSelected(_ isSelected: Bool) {
        imageView.alpha = isSelected ? 0.6 : 1
        checkView.backgroundColor = isSelected ? .ink : .black.withAlphaComponent(0.35)
        checkView.image = isSelected ? UIImage(systemName: "checkmark") : nil
        accessibilityTraits = isSelected ? [.button, .selected] : .button
    }
}
