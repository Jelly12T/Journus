import UIKit

extension UIView {

    func applyCardStyle(cornerRadius: CGFloat) {
        backgroundColor = .card
        layer.cornerRadius = cornerRadius
        layer.borderWidth = 1
        layer.borderColor = UIColor.cardLine.cgColor
    }

    func addTopLine() {
        let line = UIView()
        line.backgroundColor = .line
        line.translatesAutoresizingMaskIntoConstraints = false
        addSubview(line)
        NSLayoutConstraint.activate([
            line.topAnchor.constraint(equalTo: topAnchor),
            line.leadingAnchor.constraint(equalTo: leadingAnchor),
            line.trailingAnchor.constraint(equalTo: trailingAnchor),
            line.heightAnchor.constraint(equalToConstant: 1)
        ])
    }

    func applyFloatingGlass(cornerRadius: CGFloat) {
        backgroundColor = .clear
        let backdrop = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterialDark))
        backdrop.contentView.backgroundColor = .glassFloat
        backdrop.layer.cornerRadius = cornerRadius
        backdrop.layer.borderWidth = 1
        backdrop.layer.borderColor = UIColor.glassFloatLine.cgColor
        backdrop.clipsToBounds = true
        backdrop.frame = bounds
        backdrop.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        insertSubview(backdrop, at: 0)
    }
}
