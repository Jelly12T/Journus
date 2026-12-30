import UIKit

final class WidgetPreviewView: ScaledCanvasView {

    private let screen = UIView(frame: CGRect(x: 7, y: 7, width: 286, height: 343))

    // Khung điện thoại trong thiết kế
    override var designSize: CGSize { CGSize(width: 300, height: 350) }

    // MARK: - Setup

    override func setUpContent() {
        isUserInteractionEnabled = false
        accessibilityElementsHidden = true
        setUpPhone()
        setUpWidget()
        setUpAppIcons()
    }

    // MARK: - Phone

    private func setUpPhone() {
        let phone = UIView(frame: CGRect(x: 0, y: 0, width: 300, height: 350))
        phone.backgroundColor = .chip
        phone.layer.cornerRadius = 52
        phone.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        canvas.addSubview(phone)

        screen.clipsToBounds = true
        screen.layer.cornerRadius = 45
        screen.layer.maskedCorners = phone.layer.maskedCorners
        phone.addSubview(screen)

        let wallpaper = UIImageView(image: .widgetWallpaper)
        wallpaper.contentMode = .scaleAspectFill
        wallpaper.frame = screen.bounds
        screen.addSubview(wallpaper)

        let island = UIView(frame: CGRect(x: 103, y: 12, width: 80, height: 23))
        island.backgroundColor = .background
        island.layer.cornerRadius = 11.5
        screen.addSubview(island)
    }

    // MARK: - Widget

    private func setUpWidget() {
        let widget = UIView(frame: CGRect(x: 16, y: 58, width: 254, height: 124))
        widget.layer.cornerRadius = 21
        widget.clipsToBounds = true
        screen.addSubview(widget)

        let photo = UIImageView(image: .widgetPhoto)
        photo.contentMode = .scaleAspectFill
        photo.frame = widget.bounds
        widget.addSubview(photo)

        let shade = GradientView(frame: CGRect(x: 0, y: 37, width: 254, height: 87))
        shade.configure(from: .black.withAlphaComponent(0), to: .black.withAlphaComponent(0.68))
        widget.addSubview(shade)

        let avatar = AvatarView(frame: CGRect(x: 12, y: 12, width: 24, height: 24))
        avatar.configure(initial: "H", isHighlighted: true)
        avatar.backgroundColor = .white
        widget.addSubview(avatar)

        let note = UILabel(frame: CGRect(x: 13, y: 78, width: 160, height: 20))
        note.textColor = .white
        note.setTitle("đẹp xỉu!", size: 16, tracking: -0.025)
        widget.addSubview(note)

        let author = UILabel(frame: CGRect(x: 13, y: 98, width: 160, height: 15))
        author.text = "Hà, 5 phút trước"
        author.font = AppFont.regular(11)
        author.textColor = .white
        widget.addSubview(author)

        let camera = UIImageView(frame: CGRect(x: 195, y: 65, width: 47, height: 47))
        camera.image = UIImage(
            systemName: "camera",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)
        )
        camera.contentMode = .center
        camera.tintColor = .onInk
        camera.backgroundColor = .brand
        camera.layer.cornerRadius = 23.5
        widget.addSubview(camera)
    }

    // MARK: - App icons

    private func setUpAppIcons() {
        for y in [204, 272] {
            for x in [16, 84, 152, 220] {
                let icon = UIView(frame: CGRect(x: x, y: y, width: 50, height: 50))
                icon.backgroundColor = .white.withAlphaComponent(0.26)
                icon.layer.cornerRadius = 13
                screen.addSubview(icon)
            }
        }
    }
}
