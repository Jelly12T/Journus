import UIKit

final class InviteCoverView: ScaledCanvasView {

    // Khung ảnh bìa trong thiết kế, chiều rộng iPhone 390pt
    override var designSize: CGSize { CGSize(width: 390, height: 380) }

    // MARK: - Setup

    override func setUpContent() {
        isUserInteractionEnabled = false
    }

    // MARK: - Content

    func configure(image: UIImage?, tripName: String) {
        canvas.subviews.forEach { $0.removeFromSuperview() }

        let photo = PolaroidView(
            frame: CGRect(x: 50, y: 20, width: 290, height: 347),
            content: .init(image: image, imageHeight: 272, caption: tripName, captionSize: 34)
        )
        photo.transform = CGAffineTransform(degrees: 2)
        canvas.addSubview(photo)

        let tape = TapeView(frame: CGRect(x: 150, y: 8, width: 90, height: 24))
        tape.transform = CGAffineTransform(degrees: -3)
        canvas.addSubview(tape)
    }
}
