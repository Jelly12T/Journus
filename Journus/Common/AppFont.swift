import UIKit

enum AppFont {

    // MARK: - System

    static func regular(_ size: CGFloat) -> UIFont { .systemFont(ofSize: size, weight: .regular) }
    static func medium(_ size: CGFloat) -> UIFont { .systemFont(ofSize: size, weight: .medium) }
    static func semibold(_ size: CGFloat) -> UIFont { .systemFont(ofSize: size, weight: .semibold) }
    static func bold(_ size: CGFloat) -> UIFont { .systemFont(ofSize: size, weight: .bold) }

    // MARK: - Custom

    static func mono(_ size: CGFloat) -> UIFont { custom("GeistMono-Medium", size: size) }

    private static func custom(_ name: String, size: CGFloat) -> UIFont {
        guard let font = UIFont(name: name, size: size) else {
            assertionFailure("Thiếu font \(name), kiểm tra UIAppFonts trong Config/Info.plist")
            return .monospacedSystemFont(ofSize: size, weight: .medium)
        }
        return font
    }
}
