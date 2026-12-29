import UIKit

final class PlaceRowCell: UITableViewCell {

    static let reuseID = "PlaceRowCell"

    var onEdit: (() -> Void)?
    var onOpenPhoto: ((Photo) -> Void)?

    private let timeLabel = UILabel()
    private let nameLabel = UILabel()
    private let tipLabel = UILabel()
    private let editControl = UIControl()
    private let photoButton = UIButton()
    private var heightConstraint: NSLayoutConstraint?
    private var photo: Photo?
    private var loadTask: Task<Void, Never>?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setUp()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        loadTask?.cancel()
        photoButton.setImage(nil, for: .normal)
    }

    // MARK: - Setup

    private func setUp() {
        backgroundColor = .clear
        selectionStyle = .none
        timeLabel.font = AppFont.mono(15)
        timeLabel.textColor = .textSecondary
        nameLabel.font = AppFont.semibold(18)
        nameLabel.numberOfLines = 2
        tipLabel.font = AppFont.regular(15)
        tipLabel.textColor = .textSecondary
        tipLabel.numberOfLines = 2
        photoButton.backgroundColor = .chip
        photoButton.layer.cornerRadius = 16
        photoButton.clipsToBounds = true
        photoButton.contentHorizontalAlignment = .fill
        photoButton.contentVerticalAlignment = .fill
        photoButton.imageView?.contentMode = .scaleAspectFill

        let texts = UIStackView(arrangedSubviews: [nameLabel, tipLabel])
        texts.axis = .vertical
        let content = UIStackView(arrangedSubviews: [timeLabel, texts])
        content.spacing = 14
        content.alignment = .center
        content.isUserInteractionEnabled = false
        content.translatesAutoresizingMaskIntoConstraints = false
        editControl.addSubview(content)
        let row = UIStackView(arrangedSubviews: [editControl, photoButton])
        row.spacing = 12
        row.alignment = .center
        row.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(row)
        let height = row.heightAnchor.constraint(greaterThanOrEqualToConstant: 64)
        heightConstraint = height
        NSLayoutConstraint.activate([
            height,
            row.topAnchor.constraint(equalTo: contentView.topAnchor),
            row.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            row.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            row.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            editControl.heightAnchor.constraint(equalTo: row.heightAnchor),
            content.leadingAnchor.constraint(equalTo: editControl.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: editControl.trailingAnchor),
            content.centerYAnchor.constraint(equalTo: editControl.centerYAnchor),
            content.topAnchor.constraint(greaterThanOrEqualTo: editControl.topAnchor, constant: 8),
            timeLabel.widthAnchor.constraint(equalToConstant: 50),
            photoButton.widthAnchor.constraint(equalToConstant: 68),
            photoButton.heightAnchor.constraint(equalToConstant: 68)
        ])
        editControl.addAction(UIAction { [weak self] _ in self?.onEdit?() }, for: .touchUpInside)
        photoButton.addAction(UIAction { [weak self] _ in
            guard let self, let photo else { return }
            onOpenPhoto?(photo)
        }, for: .touchUpInside)
        editControl.isAccessibilityElement = true
        editControl.accessibilityTraits = .button
    }

    // MARK: - Content

    func configure(with row: PlanRow, loadImage: @escaping (Photo) async -> UIImage?) {
        photo = row.photo
        timeLabel.text = row.timeText
        nameLabel.text = row.place.name
        nameLabel.textColor = row.isSkipped ? .textSecondary : .ink
        tipLabel.text = row.place.tip
        tipLabel.isHidden = row.place.tip?.isEmpty ?? true
        photoButton.isHidden = row.photo == nil
        heightConstraint?.constant = row.photo == nil ? 64 : 88
        editControl.accessibilityLabel = [row.timeText, row.place.name, row.isSkipped ? "bỏ qua" : nil, row.place.tip]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
        photoButton.accessibilityLabel = "Ảnh ở \(row.place.name)"

        loadTask?.cancel()
        guard let photo = row.photo else { return }
        loadTask = Task { [weak self] in
            let image = await loadImage(photo)
            guard !Task.isCancelled else { return }
            self?.photoButton.setImage(image, for: .normal)
        }
    }
}
