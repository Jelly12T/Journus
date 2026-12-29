import UIKit

final class LoginCollageView: ScaledCanvasView {

    // Khung collage trong thiết kế, chiều rộng iPhone 390pt
    override var designSize: CGSize { CGSize(width: 390, height: 395) }
    override var pinsToBottom: Bool { true }

    // MARK: - Setup

    override func setUpContent() {
        isUserInteractionEnabled = false
        accessibilityElementsHidden = true

        addPhoto(
            frame: CGRect(x: -34, y: 12, width: 196, height: 203),
            degrees: -11,
            content: .init(image: .loginCoffee, imageHeight: 176)
        )
        addPhoto(
            frame: CGRect(x: 222, y: 0, width: 200, height: 211),
            degrees: 9,
            content: .init(image: .loginLake, imageHeight: 184)
        )
        addPhoto(
            frame: CGRect(x: 62, y: 62, width: 268, height: 317),
            degrees: -2.5,
            content: .init(
                image: .loginRailway,
                imageHeight: 250,
                caption: "đi đâu cũng có nhau",
                captionSize: 29,
                filmDate: "27 12 '26"
            )
        )
    }

    private func addPhoto(frame: CGRect, degrees: CGFloat, content: PolaroidView.Content) {
        let photo = PolaroidView(frame: frame, content: content)
        photo.transform = CGAffineTransform(degrees: degrees)
        canvas.addSubview(photo)
    }
}
