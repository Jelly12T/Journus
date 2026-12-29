import UIKit

final class LoginCollageView: UIView {

    // Khung collage trong thiết kế, chiều rộng iPhone 390pt
    private let designSize = CGSize(width: 390, height: 395)
    private let canvas = UIView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUp()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUp()
    }

    // MARK: - Setup

    private func setUp() {
        isUserInteractionEnabled = false
        accessibilityElementsHidden = true
        canvas.bounds = CGRect(origin: .zero, size: designSize)
        addSubview(canvas)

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
        photo.transform = CGAffineTransform(rotationAngle: degrees * .pi / 180)
        canvas.addSubview(photo)
    }

    // MARK: - Layout

    override func layoutSubviews() {
        super.layoutSubviews()
        let scale = min(bounds.width / designSize.width, bounds.height / designSize.height)
        guard scale > 0 else { return }
        canvas.transform = CGAffineTransform(scaleX: scale, y: scale)
        canvas.center = CGPoint(x: bounds.midX, y: bounds.maxY - designSize.height * scale / 2)
    }
}
