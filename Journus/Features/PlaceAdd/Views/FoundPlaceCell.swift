import UIKit

final class FoundPlaceCell: UITableViewCell {

    static let reuseID = "FoundPlaceCell"

    private let nameLabel = UILabel()
    private let detailLabel = UILabel()
    private let iconView = UIImageView()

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
        nameLabel.font = AppFont.semibold(18)
        nameLabel.textColor = .ink
        detailLabel.font = AppFont.regular(15)
        detailLabel.textColor = .textSecondary
        iconView.contentMode = .center
        iconView.layer.cornerRadius = 22
        iconView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 17, weight: .semibold)

        let texts = UIStackView(arrangedSubviews: [nameLabel, detailLabel])
        texts.axis = .vertical
        let row = UIStackView(arrangedSubviews: [texts, iconView])
        row.spacing = 12
        row.alignment = .center
        row.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: contentView.topAnchor),
            row.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            row.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 4),
            row.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 44),
            iconView.heightAnchor.constraint(equalToConstant: 44)
        ])
        isAccessibilityElement = true
        accessibilityTraits = .button
    }

    // MARK: - Content

    func configure(with item: PlaceAddViewModel.Item) {
        nameLabel.text = item.name
        detailLabel.text = item.detail
        detailLabel.isHidden = item.detail.isEmpty
        iconView.image = UIImage(systemName: item.isAdded ? "checkmark" : "plus")
        iconView.backgroundColor = item.isAdded ? .ink : .white
        iconView.tintColor = item.isAdded ? .white : .ink
        accessibilityLabel = item.isLocked
            ? "\(item.name), đã có trong lịch trình"
            : "\(item.isAdded ? "Bỏ" : "Thêm") \(item.name)"
    }
}
