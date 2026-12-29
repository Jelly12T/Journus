import UIKit

final class WidgetPreviewView: ScaledCanvasView {

    private let screen = UIView(frame: CGRect(x: 7, y: 7, width: 284, height: 337))

    // Khung điện thoại trong thiết kế, chiều rộng iPhone 390pt
    override var designSize: CGSize { CGSize(width: 390, height: 346) }

    // MARK: - Setup

    override func setUpContent() {
        isUserInteractionEnabled = false
        accessibilityElementsHidden = true
        setUpPhone()
        setUpWidget()
        setUpAppIcons()
        setUpFade()
    }

    // MARK: - Phone

    private func setUpPhone() {
        let phone = UIView(frame: CGRect(x: 46, y: 0, width: 298, height: 344))
        phone.backgroundColor = .ink
        phone.layer.cornerRadius = 44
        phone.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        canvas.addSubview(phone)

        screen.clipsToBounds = true
        screen.layer.cornerRadius = 37
        screen.layer.maskedCorners = phone.layer.maskedCorners
        phone.addSubview(screen)

        let wallpaper = UIImageView(image: .widgetWallpaper)
        wallpaper.contentMode = .scaleAspectFill
        wallpaper.frame = screen.bounds
        screen.addSubview(wallpaper)

        let shade = UIView(frame: screen.bounds)
        shade.backgroundColor = .ink.withAlphaComponent(0.14)
        screen.addSubview(shade)

        let island = UIView(frame: CGRect(x: 100, y: 11, width: 84, height: 24))
        island.backgroundColor = .ink
        island.layer.cornerRadius = 12
        screen.addSubview(island)
    }

    // MARK: - Widget

    private func setUpWidget() {
        let widget = UIView(frame: CGRect(x: 17, y: 56, width: 250, height: 122))
        widget.backgroundColor = .background
        widget.layer.cornerRadius = 22
        widget.layer.shadowColor = UIColor.ink.cgColor
        widget.layer.shadowOpacity = 0.3
        widget.layer.shadowOffset = CGSize(width: 0, height: 10)
        widget.layer.shadowRadius = 13
        screen.addSubview(widget)

        let photo = PolaroidView(
            frame: CGRect(x: 14, y: 14.5, width: 86, height: 93),
            content: .init(
                image: .widgetPhoto,
                imageHeight: 66,
                caption: "đẹp xỉu!",
                captionSize: 15,
                captionTop: 1,
                padding: 5
            )
        )
        photo.transform = CGAffineTransform(degrees: -3)
        widget.addSubview(photo)

        let name = UILabel(frame: CGRect(x: 112, y: 43, width: 70, height: 20))
        name.text = "Hà"
        name.font = AppFont.heavy(16)
        name.textColor = .ink
        widget.addSubview(name)

        let time = UILabel(frame: CGRect(x: 112, y: 63, width: 72, height: 17))
        time.text = "5 phút trước"
        time.font = AppFont.regular(12)
        time.textColor = .textSecondary
        time.adjustsFontSizeToFitWidth = true
        widget.addSubview(time)

        let camera = UIImageView(frame: CGRect(x: 186, y: 37, width: 48, height: 48))
        camera.image = UIImage(
            systemName: "camera",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 18, weight: .medium)
        )
        camera.contentMode = .center
        camera.tintColor = .white
        camera.backgroundColor = .brand
        camera.layer.cornerRadius = 24
        widget.addSubview(camera)
    }

    // MARK: - App icons

    private func setUpAppIcons() {
        for y in [198, 266] {
            for x in [17, 83, 149, 215] {
                let icon = UIView(frame: CGRect(x: x, y: y, width: 52, height: 52))
                icon.backgroundColor = .white.withAlphaComponent(0.4)
                icon.layer.cornerRadius = 13
                screen.addSubview(icon)
            }
        }
    }

    // MARK: - Fade

    private func setUpFade() {
        let fade = CAGradientLayer()
        fade.frame = CGRect(x: 0, y: 260, width: 390, height: 86)
        fade.colors = [UIColor.background.withAlphaComponent(0).cgColor, UIColor.background.cgColor]
        fade.locations = [0, 0.88]
        canvas.layer.addSublayer(fade)
    }
}
