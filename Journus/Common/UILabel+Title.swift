import UIKit

extension UILabel {
    // tracking tính theo phần cỡ chữ, như em trong thiết kế
    func setTitle(_ text: String, font: UIFont, tracking: CGFloat = -0.04) {
        attributedText = NSAttributedString(string: text, attributes: [
            .font: font,
            .kern: font.pointSize * tracking,
            .foregroundColor: textColor ?? .ink
        ])
    }

    func setTitle(_ text: String, size: CGFloat, tracking: CGFloat = -0.04) {
        setTitle(text, font: AppFont.bold(size), tracking: tracking)
    }
}
