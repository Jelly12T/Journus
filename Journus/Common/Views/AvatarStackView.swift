import UIKit

final class AvatarStackView: UIStackView {

    private let maxAvatars = 5
    // 38 cộng viền 3 mỗi bên
    private let avatarSize: CGFloat = 44

    func configure(initials: [String]) {
        arrangedSubviews.forEach { $0.removeFromSuperview() }
        for initial in initials.prefix(maxAvatars) {
            let avatar = AvatarView()
            avatar.configure(initial: initial, borderColor: .background)
            avatar.widthAnchor.constraint(equalToConstant: avatarSize).isActive = true
            avatar.heightAnchor.constraint(equalToConstant: avatarSize).isActive = true
            addArrangedSubview(avatar)
        }
    }
}
