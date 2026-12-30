import UIKit

final class RecapTrackView: UIControl {

    var progress: CGFloat = 0 {
        didSet { layOutProgress() }
    }

    private let baseLayer = CALayer()
    private let doneLayer = CALayer()
    private let knobLayer = CALayer()
    private var marks: [CGFloat] = []
    private var markLayers: [CALayer] = []
    private let markSize: CGFloat = 11
    private let knobSize: CGFloat = 21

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
        baseLayer.backgroundColor = UIColor.white.withAlphaComponent(0.28).cgColor
        baseLayer.cornerRadius = 1.5
        doneLayer.backgroundColor = UIColor.brand.cgColor
        doneLayer.cornerRadius = 2
        knobLayer.backgroundColor = UIColor.brand.cgColor
        knobLayer.borderColor = UIColor.white.cgColor
        knobLayer.borderWidth = 3
        knobLayer.cornerRadius = knobSize / 2
        [baseLayer, doneLayer, knobLayer].forEach(layer.addSublayer)
        isAccessibilityElement = true
        accessibilityTraits = .adjustable
        accessibilityLabel = "Thanh thời gian"
    }

    func configure(marks: [CGFloat]) {
        markLayers.forEach { $0.removeFromSuperlayer() }
        self.marks = marks
        markLayers = marks.map { _ in
            let mark = CALayer()
            mark.borderColor = UIColor.ink.cgColor
            mark.borderWidth = 2
            mark.cornerRadius = markSize / 2
            layer.insertSublayer(mark, below: knobLayer)
            return mark
        }
        setNeedsLayout()
    }

    // MARK: - Layout

    override func layoutSubviews() {
        super.layoutSubviews()
        layOutProgress()
    }

    private func layOutProgress() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let x = bounds.width * progress
        baseLayer.frame = CGRect(x: 0, y: bounds.midY - 1.5, width: bounds.width, height: 3)
        doneLayer.frame = CGRect(x: 0, y: bounds.midY - 2, width: x, height: 4)
        knobLayer.frame = CGRect(x: x - knobSize / 2, y: bounds.midY - knobSize / 2, width: knobSize, height: knobSize)
        for (mark, position) in zip(markLayers, marks) {
            mark.frame = CGRect(x: bounds.width * position - markSize / 2, y: bounds.midY - markSize / 2, width: markSize, height: markSize)
            mark.backgroundColor = (progress >= position ? UIColor.ink : .background).cgColor
        }
        CATransaction.commit()
        accessibilityValue = "\(Int((progress * 100).rounded())) phần trăm"
    }

    // MARK: - Touches

    override func beginTracking(_ touch: UITouch, with event: UIEvent?) -> Bool {
        sendActions(for: .editingDidBegin)
        move(to: touch)
        return true
    }

    override func continueTracking(_ touch: UITouch, with event: UIEvent?) -> Bool {
        move(to: touch)
        return true
    }

    override func endTracking(_ touch: UITouch?, with event: UIEvent?) {
        sendActions(for: .editingDidEnd)
    }

    override func cancelTracking(with event: UIEvent?) {
        sendActions(for: .editingDidEnd)
    }

    private func move(to touch: UITouch) {
        guard bounds.width > 0 else { return }
        send((touch.location(in: self).x / bounds.width).clamped)
    }

    private func send(_ value: CGFloat) {
        progress = value
        sendActions(for: .valueChanged)
    }

    override func accessibilityIncrement() { send((progress + 0.1).clamped) }
    override func accessibilityDecrement() { send((progress - 0.1).clamped) }
}
