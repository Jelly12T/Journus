import UIKit

final class AmbientView: UIView {

    private struct Glow {
        let color: UIColor
        let center: CGPoint
        let radius: CGSize
    }

    private let tintHeight: CGFloat = 520
    private let glowLayers = [CAGradientLayer(), CAGradientLayer()]
    private var isTinted = false
    private var tintTask: Task<Void, Never>?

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
        backgroundColor = .clear
        for glowLayer in glowLayers {
            glowLayer.type = .radial
            layer.addSublayer(glowLayer)
        }
        showNeutral()
    }

    // MARK: - Content

    // Không có ảnh thì chỉ hắt sáng trắng nhẹ
    func configure(with image: UIImage?) {
        tintTask?.cancel()
        guard let image else { return showNeutral() }
        tintTask = Task { [weak self] in
            let tint = await AmbientTint.make(from: image)
            guard !Task.isCancelled else { return }
            if let tint { self?.show(tint) } else { self?.showNeutral() }
        }
    }

    func waitForTint() async {
        await tintTask?.value
    }

    private func show(_ tint: AmbientTint) {
        apply([
            Glow(color: tint.left.withAlphaComponent(0.62), center: CGPoint(x: 0.08, y: 0), radius: CGSize(width: 0.95, height: 0.78)),
            Glow(color: tint.right.withAlphaComponent(0.5), center: CGPoint(x: 1, y: 0), radius: CGSize(width: 0.9, height: 0.7))
        ], isTinted: true)
    }

    private func showNeutral() {
        apply([
            Glow(color: .white.withAlphaComponent(0.075), center: CGPoint(x: 0.5, y: 0), radius: CGSize(width: 1.1, height: 0.46))
        ], isTinted: false)
    }

    private func apply(_ glows: [Glow], isTinted: Bool) {
        self.isTinted = isTinted
        for (index, glowLayer) in glowLayers.enumerated() {
            glowLayer.isHidden = !glows.indices.contains(index)
            guard glows.indices.contains(index) else { continue }
            let glow = glows[index]
            glowLayer.colors = [glow.color.cgColor, glow.color.withAlphaComponent(0).cgColor]
            glowLayer.startPoint = glow.center
            glowLayer.endPoint = CGPoint(x: glow.center.x + glow.radius.width, y: glow.center.y + glow.radius.height)
        }
        setNeedsLayout()
    }

    // MARK: - Layout

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for glowLayer in glowLayers {
            glowLayer.frame = CGRect(x: 0, y: 0, width: bounds.width, height: isTinted ? tintHeight : bounds.height)
        }
        CATransaction.commit()
    }
}

// MARK: - UIViewController

extension UIViewController {
    func addAmbientView() -> AmbientView {
        let ambientView = AmbientView(frame: view.bounds)
        ambientView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.insertSubview(ambientView, at: 0)
        return ambientView
    }
}
