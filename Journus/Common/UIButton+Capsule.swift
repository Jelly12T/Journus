import UIKit

extension UIButton.Configuration {

    static func capsule(
        title: String,
        font: UIFont = AppFont.semibold(17),
        background: UIColor = .ink,
        foreground: UIColor = .white,
        symbol: String? = nil
    ) -> UIButton.Configuration {
        var configuration = UIButton.Configuration.filled()
        configuration.attributedTitle = AttributedString(title, attributes: AttributeContainer([.font: font]))
        configuration.titleLineBreakMode = .byTruncatingTail
        configuration.baseBackgroundColor = background
        configuration.baseForegroundColor = foreground
        configuration.cornerStyle = .capsule
        configuration.image = symbol.flatMap { UIImage(systemName: $0) }
        configuration.imagePadding = 8
        configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: font.pointSize, weight: .medium)
        return configuration
    }

    static func text(_ title: String, foreground: UIColor = .ink) -> UIButton.Configuration {
        var configuration = UIButton.Configuration.plain()
        configuration.attributedTitle = AttributedString(title, attributes: AttributeContainer([.font: AppFont.semibold(17)]))
        configuration.baseForegroundColor = foreground
        return configuration
    }

    static func circle(
        symbol: String,
        pointSize: CGFloat = 18,
        background: UIColor = .clear,
        foreground: UIColor = .ink
    ) -> UIButton.Configuration {
        var configuration = UIButton.Configuration.filled()
        configuration.baseBackgroundColor = background
        configuration.baseForegroundColor = foreground
        configuration.cornerStyle = .capsule
        configuration.contentInsets = .zero
        configuration.image = UIImage(systemName: symbol)
        configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: pointSize, weight: .semibold)
        return configuration
    }
}
