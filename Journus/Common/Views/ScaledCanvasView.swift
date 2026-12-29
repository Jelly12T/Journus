import UIKit

class ScaledCanvasView: UIView {

    let canvas = UIView()

    var designSize: CGSize { .zero }
    var pinsToBottom: Bool { false }

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUpCanvas()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUpCanvas()
    }

    func setUpContent() {}

    private func setUpCanvas() {
        backgroundColor = .clear
        canvas.bounds = CGRect(origin: .zero, size: designSize)
        addSubview(canvas)
        setUpContent()
    }

    // MARK: - Layout

    override func layoutSubviews() {
        super.layoutSubviews()
        guard designSize.width > 0, designSize.height > 0 else { return }
        let scale = min(bounds.width / designSize.width, bounds.height / designSize.height)
        guard scale > 0 else { return }
        canvas.transform = CGAffineTransform(scaleX: scale, y: scale)
        canvas.center = CGPoint(
            x: bounds.midX,
            y: pinsToBottom ? bounds.maxY - designSize.height * scale / 2 : bounds.midY
        )
    }
}

// MARK: - Rotation

extension CGAffineTransform {
    init(degrees: CGFloat) {
        self.init(rotationAngle: degrees * .pi / 180)
    }
}
