import UIKit

enum AppFont {

    // MARK: - System

    static func regular(_ size: CGFloat) -> UIFont { .systemFont(ofSize: size, weight: .regular) }
    static func medium(_ size: CGFloat) -> UIFont { .systemFont(ofSize: size, weight: .medium) }
    static func semibold(_ size: CGFloat) -> UIFont { .systemFont(ofSize: size, weight: .semibold) }
    static func heavy(_ size: CGFloat) -> UIFont { .systemFont(ofSize: size, weight: .heavy) }

    // MARK: - Custom

    static func handwriting(_ size: CGFloat) -> UIFont { custom("PatrickHand-Regular", size: size) }

    static func film(_ size: CGFloat) -> UIFont { custom("VT323-Regular", size: size) }

    private static func custom(_ name: String, size: CGFloat) -> UIFont {
        guard let font = UIFont(name: name, size: size) else {
            assertionFailure("Thiếu font \(name), kiểm tra UIAppFonts trong Config/Info.plist")
            return .systemFont(ofSize: size)
        }
        return font
    }
}
