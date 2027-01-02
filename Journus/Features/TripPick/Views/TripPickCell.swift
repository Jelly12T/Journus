import UIKit

final class TripPickCell: UITableViewCell {

    static let reuseID = "TripPickCell"

    private let coverView = UIImageView()
    private let nameLabel = UILabel()
    private let detailLabel = UILabel()
    private let lineView = UIView()
    private let coverSize: CGFloat = 48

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
        coverView.layer.cornerRadius = 15
        coverView.clipsToBounds = true
        coverView.tintColor = .ink
        coverView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 19, weight: .medium)
        nameLabel.font = AppFont.semibold(17)
        nameLabel.textColor = .ink
        detailLabel.font = AppFont.regular(15)
        detailLabel.textColor = .textSecondary
        lineView.backgroundColor = .line

        let texts = UIStackView(arrangedSubviews: [nameLabel, detailLabel])
        texts.axis = .vertical
        for view in [coverView, texts, lineView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview(view)
        }
        NSLayoutConstraint.activate([
            coverView.widthAnchor.constraint(equalToConstant: coverSize),
            coverView.heightAnchor.constraint(equalToConstant: coverSize),
            coverView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            coverView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            texts.leadingAnchor.constraint(equalTo: coverView.trailingAnchor, constant: 13),
            texts.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            texts.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            lineView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            lineView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            lineView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            lineView.heightAnchor.constraint(equalToConstant: 1)
        ])
        isAccessibilityElement = true
        accessibilityTraits = .button
    }

    // MARK: - Content

    func configure(with item: TripPickViewModel.Item?) {
        nameLabel.text = item?.name ?? "Tạo chuyến mới"
        detailLabel.text = item?.detail
        detailLabel.isHidden = item == nil
        lineView.isHidden = item == nil
        coverView.image = item == nil ? UIImage(systemName: "plus") : item?.cover
        coverView.contentMode = item == nil ? .center : .scaleAspectFill
        coverView.backgroundColor = item == nil ? .soft : .chip
        accessibilityLabel = [nameLabel.text, item?.detail].compactMap { $0 }.joined(separator: ", ")
    }
}
