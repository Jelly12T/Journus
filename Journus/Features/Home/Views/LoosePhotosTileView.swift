import UIKit

final class LoosePhotosTileView: UIControl {

    private let size: CGFloat = 136
    private let gap: CGFloat = 3
    private let columns = 2
    private let maxPhotos = 4
    private var loadTasks: [Task<Void, Never>] = []

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.6 : 1 }
    }

    init(photos: [Photo], loadImage: @escaping (Photo) async -> UIImage?) {
        super.init(frame: .zero)
        let card = makeCard(Array(photos.prefix(maxPhotos)), loadImage: loadImage)

        let titleLabel = UILabel()
        titleLabel.text = "Ảnh lẻ"
        titleLabel.font = AppFont.semibold(16)
        titleLabel.textColor = .ink

        let countLabel = UILabel()
        countLabel.text = "\(photos.count) ảnh"
        countLabel.font = AppFont.regular(14)
        countLabel.textColor = .textSecondary

        let stack = UIStackView(arrangedSubviews: [card, titleLabel, countLabel])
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
        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = "Ảnh lẻ, \(photos.count) ảnh"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        loadTasks.forEach { $0.cancel() }
    }

    // MARK: - Card

    private func makeCard(_ photos: [Photo], loadImage: @escaping (Photo) async -> UIImage?) -> UIView {
        let rows = stride(from: 0, to: photos.count, by: columns).map { start in
            let row = UIStackView(arrangedSubviews: photos[start..<min(start + columns, photos.count)].map {
                makeImageView(for: $0, loadImage: loadImage)
            })
            row.spacing = gap
            row.distribution = .fillEqually
            return row
        }
        let card = UIStackView(arrangedSubviews: rows)
        card.axis = .vertical
        card.spacing = gap
        card.distribution = .fillEqually
        card.layer.cornerRadius = 26
        card.clipsToBounds = true
        card.heightAnchor.constraint(equalToConstant: size).isActive = true
        return card
    }

    private func makeImageView(for photo: Photo, loadImage: @escaping (Photo) async -> UIImage?) -> UIImageView {
        let imageView = StripImageView()
        loadTasks.append(Task { [weak imageView] in
            let image = await loadImage(photo)
            guard !Task.isCancelled else { return }
            imageView?.image = image
        })
        return imageView
    }
}
