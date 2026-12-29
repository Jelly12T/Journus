import UIKit

final class MemberRowView: UIStackView {

    init(item: TripInfoViewModel.MemberItem) {
        super.init(frame: .zero)
        spacing = 12
        alignment = .center

        let avatar = AvatarView()
        avatar.configure(initial: item.initial, isHighlighted: item.isMe)

        let nameLabel = UILabel()
        nameLabel.text = item.name
        nameLabel.font = AppFont.semibold(17)
        nameLabel.textColor = .ink

        let noteLabel = UILabel()
        noteLabel.text = item.note
        noteLabel.font = AppFont.regular(15)
        noteLabel.textColor = .textSecondary
        noteLabel.setContentHuggingPriority(.required, for: .horizontal)
        noteLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        [avatar, nameLabel, noteLabel].forEach(addArrangedSubview)
        NSLayoutConstraint.activate([
            avatar.widthAnchor.constraint(equalToConstant: 40),
            avatar.heightAnchor.constraint(equalToConstant: 40),
            heightAnchor.constraint(equalToConstant: 56)
        ])
        isAccessibilityElement = true
        accessibilityLabel = [item.name, item.note].compactMap { $0 }.joined(separator: ", ")
    }

    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
