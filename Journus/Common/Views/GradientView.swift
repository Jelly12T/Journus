import UIKit

final class GradientView: UIView {

    override static var layerClass: AnyClass { CAGradientLayer.self }

    func configure(from top: UIColor, to bottom: UIColor, end: CGFloat = 1) {
        isUserInteractionEnabled = false
        backgroundColor = .clear
        guard let gradient = layer as? CAGradientLayer else { return }
        gradient.colors = [top.cgColor, bottom.cgColor]
        gradient.locations = [0, NSNumber(value: end)]
    }
}
