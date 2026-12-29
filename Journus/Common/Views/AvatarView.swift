import UIKit

final class AvatarView: UILabel {

    private static let palette: [UIColor] = [.avatarTeal, .avatarRust, .brand, .ink]

    func configure(initial: String, colorIndex: Int, borderColor: UIColor) {
        text = initial
        textColor = .white
        textAlignment = .center
        backgroundColor = Self.palette[colorIndex % Self.palette.count]
        clipsToBounds = true
        layer.borderWidth = 2
        layer.borderColor = borderColor.cgColor
    }

    // MARK: - Layout

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
        // Thiết kế: chữ 14 trên hình tròn 34, chữ 26 trên hình tròn 64
        let size = bounds.height * 0.41
        if font.pointSize != size { font = AppFont.semibold(size) }
    }
}
