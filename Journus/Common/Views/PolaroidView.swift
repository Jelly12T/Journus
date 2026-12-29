import UIKit

final class PolaroidView: UIView {

    struct Content {
        let image: UIImage?
        let imageHeight: CGFloat
        var caption: String?
        var captionSize: CGFloat = 26
        var captionTop: CGFloat = 4
        var filmDate: String?
        var filmDateSize: CGFloat = 20
        var padding: CGFloat = 9
    }

    private let content: Content
    private let imageView = UIImageView()
    private let captionLabel = UILabel()
    private let dateLabel = UILabel()

    init(frame: CGRect, content: Content) {
        self.content = content
        super.init(frame: frame)
        setUp()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Setup

    private func setUp() {
        backgroundColor = .white
        layer.cornerRadius = 2
        layer.shadowColor = UIColor.ink.cgColor
        layer.shadowOpacity = 0.2
        layer.shadowOffset = CGSize(width: 0, height: 12)
        layer.shadowRadius = 14
        layer.allowsEdgeAntialiasing = true

        imageView.image = content.image
        imageView.backgroundColor = .sky
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.allowsEdgeAntialiasing = true
        addSubview(imageView)

        captionLabel.text = content.caption
        captionLabel.font = AppFont.handwriting(content.captionSize)
        captionLabel.textColor = .brand
        captionLabel.textAlignment = .center
        captionLabel.adjustsFontSizeToFitWidth = true
        captionLabel.minimumScaleFactor = 0.5
        captionLabel.baselineAdjustment = .alignCenters
        addSubview(captionLabel)

        dateLabel.text = content.filmDate
        dateLabel.font = AppFont.film(content.filmDateSize)
        dateLabel.textColor = .filmDate
        dateLabel.layer.shadowColor = UIColor.filmGlow.cgColor
        dateLabel.layer.shadowOpacity = 0.9
        dateLabel.layer.shadowOffset = .zero
        dateLabel.layer.shadowRadius = 2.5
        addSubview(dateLabel)
    }

    // MARK: - Layout

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.shadowPath = UIBezierPath(rect: bounds).cgPath

        imageView.frame = CGRect(
            x: content.padding,
            y: content.padding,
            width: bounds.width - content.padding * 2,
            height: content.imageHeight
        )
        captionLabel.frame = CGRect(
            x: content.padding,
            y: imageView.frame.maxY + content.captionTop,
            width: imageView.frame.width,
            height: captionLabel.intrinsicContentSize.height
        )
        let dateSize = dateLabel.intrinsicContentSize
        dateLabel.frame = CGRect(
            x: imageView.frame.maxX - 8 - dateSize.width,
            y: imageView.frame.maxY - 4 - dateSize.height,
            width: dateSize.width,
            height: dateSize.height
        )
    }
}
