import UIKit

final class CommentCell: UITableViewCell {

    static let reuseID = "CommentCell"

    private let avatarView = AvatarView()
    private let nameLabel = UILabel()
    private let commentLabel = UILabel()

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
        nameLabel.font = AppFont.medium(14)
        nameLabel.textColor = .textSecondary
        nameLabel.setContentHuggingPriority(.required, for: .vertical)
        commentLabel.font = AppFont.regular(17)
        commentLabel.textColor = .ink
        commentLabel.numberOfLines = 0

        let texts = UIStackView(arrangedSubviews: [nameLabel, commentLabel])
        texts.axis = .vertical
        let row = UIStackView(arrangedSubviews: [avatarView, texts])
        row.spacing = 12
        row.alignment = .top
        row.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 9),
            row.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -9),
            row.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            avatarView.widthAnchor.constraint(equalToConstant: 38),
            avatarView.heightAnchor.constraint(equalToConstant: 38)
        ])
    }

    // MARK: - Content

    func configure(with item: PhotoCommentsViewModel.Item) {
        avatarView.configure(initial: item.initial)
        nameLabel.text = item.name
        commentLabel.text = item.text
    }
}
