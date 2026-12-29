import UIKit

final class ShutterButton: UIButton {

    private let core = UIView()
    private let ringLayer = CAShapeLayer()
    private var isRecording = false

    override var isHighlighted: Bool {
        didSet { core.alpha = isHighlighted && !isRecording ? 0.6 : 1 }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUp()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUp()
    }

    private func setUp() {
        core.isUserInteractionEnabled = false
        core.backgroundColor = .brand
        addSubview(core)
        layer.borderColor = UIColor.white.cgColor
        layer.borderWidth = 4
        ringLayer.fillColor = nil
        ringLayer.strokeColor = UIColor.white.cgColor
        ringLayer.lineWidth = 6
        ringLayer.lineCap = .round
        ringLayer.isHidden = true
        layer.addSublayer(ringLayer)
    }

    // MARK: - Recording

    func setRecording(_ isRecording: Bool) {
        guard self.isRecording != isRecording else { return }
        self.isRecording = isRecording
        ringLayer.isHidden = !isRecording
        ringLayer.removeAllAnimations()
        layer.borderWidth = isRecording ? 0 : 4
        if isRecording {
            let progress = CABasicAnimation(keyPath: "strokeEnd")
            progress.fromValue = 0
            progress.toValue = 1
            progress.duration = AppDefaults.maxVideoDuration
            ringLayer.add(progress, forKey: "progress")
        }
        UIView.animate(withDuration: 0.2) { self.layoutCore() }
    }

    // MARK: - Layout

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.width / 2
        ringLayer.frame = bounds
        ringLayer.path = UIBezierPath(
            arcCenter: CGPoint(x: bounds.midX, y: bounds.midY),
            radius: bounds.width / 2 + 5,
            startAngle: -.pi / 2,
            endAngle: .pi * 1.5,
            clockwise: true
        ).cgPath
        layoutCore()
    }

    private func layoutCore() {
        // Nút tròn cách viền 5, lúc quay thu lại thành ô vuông cạnh 46
        core.frame = isRecording
            ? CGRect(x: bounds.midX - 23, y: bounds.midY - 23, width: 46, height: 46)
            : bounds.insetBy(dx: 9, dy: 9)
        core.layer.cornerRadius = isRecording ? 13 : core.bounds.width / 2
    }
}
