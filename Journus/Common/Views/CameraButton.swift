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
        configuration = .circle(symbol: "camera", pointSize: 26, background: .brand, foreground: .onInk)
        accessibilityLabel = "Chụp ảnh"
        ring.backgroundColor = .white.withAlphaComponent(0.16)
        ring.isUserInteractionEnabled = false
        insertSubview(ring, at: 0)
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.5
        layer.shadowOffset = CGSize(width: 0, height: 12)
        layer.shadowRadius = 16
    }

    // MARK: - Layout

    override func layoutSubviews() {
        super.layoutSubviews()
        sendSubviewToBack(ring)
        ring.frame = bounds.insetBy(dx: -5, dy: -5)
        ring.layer.cornerRadius = ring.bounds.width / 2
        layer.shadowPath = UIBezierPath(ovalIn: bounds).cgPath
    }
}
