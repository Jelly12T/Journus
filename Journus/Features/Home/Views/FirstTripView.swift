import UIKit

final class FirstTripView: ScaledCanvasView {

    var onTap: (() -> Void)?

    private let card = UIControl()
    private let frameLayer = CAShapeLayer()

    // Khung thẻ trong thiết kế, chiều rộng iPhone 390pt
    override var designSize: CGSize { CGSize(width: 390, height: 344) }

    // MARK: - Setup

    override func setUpContent() {
        card.bounds = CGRect(x: 0, y: 0, width: 276, height: 318)
        card.center = CGPoint(x: 195, y: 177)
        card.transform = CGAffineTransform(degrees: -2)
        card.backgroundColor = .white
        card.layer.cornerRadius = 2
        card.layer.shadowColor = UIColor.ink.cgColor
        card.layer.shadowOpacity = 0.18
        card.layer.shadowOffset = CGSize(width: 0, height: 10)
        card.layer.shadowRadius = 12
        card.layer.allowsEdgeAntialiasing = true
        card.isAccessibilityElement = true
        card.accessibilityTraits = .button
        card.accessibilityLabel = "Tạo chuyến đầu tiên"
        card.addAction(UIAction { [weak self] _ in self?.onTap?() }, for: .touchUpInside)
        canvas.addSubview(card)

        let photoFrame = CGRect(x: 12, y: 12, width: 252, height: 236)
        frameLayer.path = UIBezierPath(roundedRect: photoFrame, cornerRadius: 2).cgPath
        frameLayer.fillColor = UIColor.sky.withAlphaComponent(0.35).cgColor
        frameLayer.strokeColor = UIColor.dash.cgColor
        frameLayer.lineWidth = 1.5
        frameLayer.lineDashPattern = [5, 4]
        card.layer.addSublayer(frameLayer)

        let plus = UIImageView(frame: CGRect(x: 0, y: 0, width: 72, height: 72))
        plus.center = CGPoint(x: photoFrame.midX, y: photoFrame.midY)
        plus.image = UIImage(
            systemName: "plus",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 28, weight: .regular)
        )
        plus.contentMode = .center
        plus.tintColor = .white
        plus.backgroundColor = .brand
        plus.layer.cornerRadius = 36
        card.addSubview(plus)

        let caption = UILabel(frame: CGRect(x: 12, y: 248, width: 252, height: 66))
        caption.text = "chuyến đầu tiên"
        caption.font = AppFont.handwriting(32)
        caption.textColor = .brand
        caption.textAlignment = .center
        card.addSubview(caption)

        let tape = TapeView(frame: CGRect(x: 92, y: -12, width: 90, height: 24))
        tape.transform = CGAffineTransform(degrees: -3)
        card.addSubview(tape)
    }
}
