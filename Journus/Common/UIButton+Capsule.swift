import UIKit

extension UIButton.Configuration {

    static func capsule(
        title: String,
        font: UIFont = AppFont.semibold(17),
        background: UIColor = .ink,
        foreground: UIColor = .onInk,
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

    // Nút phụ, nền trắng mờ
    static func softCapsule(
        title: String,
        font: UIFont = AppFont.semibold(17),
        symbol: String? = nil
    ) -> UIButton.Configuration {
        var configuration = capsule(title: title, font: font, background: .soft, foreground: .ink, symbol: symbol)
        configuration.background.strokeColor = .cardLine
        configuration.background.strokeWidth = 1
        return configuration
    }

    static func text(
        _ title: String,
        font: UIFont = AppFont.semibold(17),
        foreground: UIColor = .ink
    ) -> UIButton.Configuration {
        var configuration = UIButton.Configuration.plain()
        configuration.attributedTitle = AttributedString(title, attributes: AttributeContainer([.font: font]))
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

// MARK: - Glass

extension UIButton.Configuration {

    enum GlassStyle {
        // Nằm trên ảnh
        case onPhoto
        // Nổi trên nền app
        case floating
        // Nằm trên nền ảnh làm mờ
        case light

        var fill: UIColor {
            switch self {
            case .onPhoto: .glass
            case .floating: .glassFloat
            case .light: .glassLight
            }
        }

        var line: UIColor { self == .onPhoto ? .glassLine : .glassFloatLine }
    }

    func onGlass(_ style: GlassStyle) -> UIButton.Configuration {
        var configuration = self
        configuration.baseBackgroundColor = style.fill
        configuration.background.visualEffect = UIBlurEffect(style: .systemUltraThinMaterialDark)
        configuration.background.strokeColor = style.line
        configuration.background.strokeWidth = 1
        return configuration
    }
}
