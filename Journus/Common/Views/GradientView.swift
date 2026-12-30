import UIKit

final class GradientView: UIView {

    override static var layerClass: AnyClass { CAGradientLayer.self }

    func configure(from top: UIColor, to bottom: UIColor, end: CGFloat = 1) {
        configure([(top, 0), (bottom, end)])
    }

    func configure(_ stops: [(color: UIColor, location: CGFloat)]) {
        isUserInteractionEnabled = false
        backgroundColor = .clear
        guard let gradient = layer as? CAGradientLayer else { return }
        gradient.colors = stops.map(\.color.cgColor)
        gradient.locations = stops.map { NSNumber(value: $0.location) }
    }
}
