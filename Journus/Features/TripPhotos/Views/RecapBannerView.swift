import UIKit

final class RecapBannerView: UIControl {

    private let lineLayer = CAShapeLayer()
    private let titleLabel = UILabel()
    private let playView = UIImageView(image: UIImage(systemName: "play.fill"))
    private let playSize: CGFloat = 52
    private let designSize = CGSize(width: 366, height: 116)

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.6 : 1 }
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        applyCardStyle(cornerRadius: 34)
        clipsToBounds = true
        lineLayer.strokeColor = UIColor.brand.cgColor
        lineLayer.fillColor = nil
        lineLayer.lineWidth = 5
        layer.addSublayer(lineLayer)
        titleLabel.textColor = .ink
        titleLabel.setTitle("Xem hồi ức", size: 24, tracking: -0.03)
        playView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 19, weight: .semibold)
        playView.contentMode = .center
        playView.tintColor = .onInk
        playView.backgroundColor = .ink
        playView.layer.cornerRadius = playSize / 2
        addSubview(titleLabel)
        addSubview(playView)
        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = "Xem hồi ức"
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        titleLabel.sizeToFit()
        titleLabel.frame.origin = CGPoint(x: 20, y: bounds.height - 16 - titleLabel.bounds.height)
        playView.frame = CGRect(x: bounds.width - 16 - playSize, y: bounds.height - 16 - playSize, width: playSize, height: playSize)
        let path = UIBezierPath()
        path.move(to: CGPoint(x: 176, y: 126))
        path.addCurve(to: CGPoint(x: 236, y: 66), controlPoint1: CGPoint(x: 188, y: 84), controlPoint2: CGPoint(x: 214, y: 104))
        path.addCurve(to: CGPoint(x: 376, y: 22), controlPoint1: CGPoint(x: 258, y: 28), controlPoint2: CGPoint(x: 292, y: 14))
        path.apply(CGAffineTransform(scaleX: bounds.width / designSize.width, y: 1))
        lineLayer.path = path.cgPath
    }
}
