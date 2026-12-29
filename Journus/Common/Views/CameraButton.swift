import UIKit

final class CameraButton: UIButton {

    private let ring = UIView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUp()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUp()
    }

    private func setUp() {
        configuration = .circle(symbol: "camera", pointSize: 26, background: .brand, foreground: .ink)
        accessibilityLabel = "Chụp ảnh"
        ring.backgroundColor = .background
        ring.isUserInteractionEnabled = false
        insertSubview(ring, at: 0)
    }

    // MARK: - Layout

    override func layoutSubviews() {
        super.layoutSubviews()
        sendSubviewToBack(ring)
        ring.frame = bounds.insetBy(dx: -6, dy: -6)
        ring.layer.cornerRadius = ring.bounds.width / 2
    }
}
