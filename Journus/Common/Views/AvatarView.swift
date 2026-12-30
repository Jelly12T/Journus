import UIKit

final class AvatarView: UILabel {

    func configure(initial: String, isHighlighted: Bool = false, borderColor: UIColor? = nil) {
        text = initial
        textAlignment = .center
        textColor = isHighlighted ? .onInk : .ink
        backgroundColor = isHighlighted ? .ink : .chip
        clipsToBounds = true
        layer.borderWidth = borderColor == nil ? 0 : 3
        layer.borderColor = borderColor?.cgColor
    }

    // MARK: - Layout

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
        // Thiết kế: chữ 17 trên hình tròn 40
        let size = (bounds.height * 0.42).rounded()
        if font.pointSize != size { font = AppFont.semibold(size) }
    }
}
