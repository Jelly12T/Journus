import UIKit

final class NextPlaceCell: UITableViewCell {

    static let reuseID = "NextPlaceCell"

    var onEdit: (() -> Void)?
    var onDirections: (() -> Void)?

    private let timeLabel = UILabel()
    private let nameLabel = UILabel()
    private let editControl = UIControl()
    private let directionsButton = UIButton()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setUp()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Setup

    private func setUp() {
        backgroundColor = .clear
        selectionStyle = .none
        let card = UIView()
        card.backgroundColor = .white
        card.layer.cornerRadius = 28

        let dot = UIView()
        dot.backgroundColor = .brand
        dot.layer.cornerRadius = 5
        let captionLabel = UILabel()
        captionLabel.text = "Tiếp theo"
        captionLabel.font = AppFont.semibold(15)
        captionLabel.textColor = .ink
        timeLabel.font = AppFont.mono(15)
        timeLabel.textColor = .ink
        timeLabel.setContentHuggingPriority(.required, for: .horizontal)
        nameLabel.textColor = .ink
        nameLabel.numberOfLines = 0

        let topRow = UIStackView(arrangedSubviews: [dot, captionLabel, timeLabel])
        topRow.spacing = 8
        topRow.alignment = .center
        let texts = UIStackView(arrangedSubviews: [topRow, nameLabel])
        texts.axis = .vertical
        texts.spacing = 6
        texts.isUserInteractionEnabled = false
        for (view, parent) in [(card, contentView), (editControl, card), (directionsButton, card), (texts, editControl)] {
            view.translatesAutoresizingMaskIntoConstraints = false
            parent.addSubview(view)
        }
        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8),
            card.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -8),
            card.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            card.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),
            dot.widthAnchor.constraint(equalToConstant: 10),
            dot.heightAnchor.constraint(equalToConstant: 10),
            editControl.topAnchor.constraint(equalTo: card.topAnchor),
            editControl.leadingAnchor.constraint(equalTo: card.leadingAnchor),
            editControl.trailingAnchor.constraint(equalTo: card.trailingAnchor),
            texts.topAnchor.constraint(equalTo: editControl.topAnchor, constant: 16),
            texts.leadingAnchor.constraint(equalTo: editControl.leadingAnchor, constant: 18),
            texts.trailingAnchor.constraint(equalTo: editControl.trailingAnchor, constant: -18),
            texts.bottomAnchor.constraint(equalTo: editControl.bottomAnchor, constant: -12),
            directionsButton.topAnchor.constraint(equalTo: editControl.bottomAnchor),
            directionsButton.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 18),
            directionsButton.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -18),
            directionsButton.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -18),
            directionsButton.heightAnchor.constraint(equalToConstant: 50)
        ])
        editControl.addAction(UIAction { [weak self] _ in self?.onEdit?() }, for: .touchUpInside)
        directionsButton.addAction(UIAction { [weak self] _ in self?.onDirections?() }, for: .touchUpInside)
        editControl.isAccessibilityElement = true
        editControl.accessibilityTraits = .button
    }

    // MARK: - Content

    func configure(with row: PlanRow, directionsTitle: String) {
        timeLabel.text = row.timeText
        nameLabel.setTitle(row.place.name, size: 28, tracking: -0.03)
        showDirections(directionsTitle)
        editControl.accessibilityLabel = "Tiếp theo, \(row.timeText), \(row.place.name). Chạm để sửa"
    }

    func showDirections(_ title: String) {
        directionsButton.configuration = .capsule(title: title, font: AppFont.semibold(16), symbol: "location")
    }
}
