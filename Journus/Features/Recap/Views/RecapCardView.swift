import UIKit

final class RecapCardView: UIView {

    struct Content {
        let image: UIImage?
        let videoURL: URL?
        let caption: String
        // Chỉ ảnh lớn mới có giờ
        let time: String?
    }

    private let content: Content
    private let clipView = UIView()
    private let imageView = UIImageView()
    private var playerView: LoopingPlayerView?
    private var isPlaying = false

    init(size: CGSize, content: Content) {
        self.content = content
        super.init(frame: CGRect(origin: .zero, size: size))
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.6
        layer.shadowRadius = 22
        layer.shadowOffset = CGSize(width: 0, height: 18)
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: 28).cgPath
        clipView.frame = bounds
        clipView.layer.cornerRadius = 28
        clipView.layer.cornerCurve = .continuous
        clipView.clipsToBounds = true
        clipView.backgroundColor = .card
        addSubview(clipView)
        addImage()
        addCaption()
        addTags()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Setup

    private func addImage() {
        imageView.image = content.image
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.frame = bounds
        clipView.addSubview(imageView)
    }

    private func addCaption() {
        guard !content.caption.isEmpty else { return }
        let isMain = content.time != nil
        let shade = GradientView(frame: CGRect(x: 0, y: bounds.height - 90, width: bounds.width, height: 90))
        shade.configure(from: .black.withAlphaComponent(0), to: .black.withAlphaComponent(0.76), end: 0.72)
        clipView.addSubview(shade)
        let label = UILabel()
        label.text = content.caption
        label.font = AppFont.semibold(isMain ? 19 : 14)
        label.textColor = .white
        label.numberOfLines = isMain ? 2 : 1
        let width = bounds.width - 28
        let height = label.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude)).height
        label.frame = CGRect(x: 14, y: bounds.height - 13 - height, width: width, height: height)
        clipView.addSubview(label)
    }

    private func addTags() {
        guard let time = content.time else { return }
        let timeTag = makeTag(NSAttributedString(string: time, attributes: [.font: AppFont.mono(14), .foregroundColor: UIColor.stamp]))
        timeTag.frame.origin = CGPoint(x: bounds.width - timeTag.bounds.width - 12, y: 12)
        clipView.addSubview(timeTag)
        guard content.videoURL != nil else { return }
        let text = NSMutableAttributedString()
        let icon = UIImage(systemName: "play.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 10))
        text.append(NSAttributedString(attachment: NSTextAttachment(image: icon?.withTintColor(.white) ?? UIImage())))
        text.append(NSAttributedString(string: " Video"))
        text.addAttributes([.font: AppFont.semibold(14), .foregroundColor: UIColor.white], range: NSRange(location: 0, length: text.length))
        let videoTag = makeTag(text)
        videoTag.frame.origin = CGPoint(x: 12, y: 12)
        clipView.addSubview(videoTag)
    }

    private func makeTag(_ text: NSAttributedString) -> UILabel {
        let label = UILabel()
        label.attributedText = text
        label.textAlignment = .center
        label.backgroundColor = UIColor.onInk.withAlphaComponent(0.66)
        label.layer.cornerRadius = 13
        label.clipsToBounds = true
        label.frame.size = CGSize(width: ceil(label.intrinsicContentSize.width) + 18, height: 26)
        return label
    }

    // MARK: - Video

    func setPlaying(_ isPlaying: Bool) {
        guard let videoURL = content.videoURL, isPlaying != self.isPlaying else { return }
        self.isPlaying = isPlaying
        if let playerView {
            return isPlaying ? playerView.resume() : playerView.stop()
        }
        let playerView = LoopingPlayerView(frame: bounds)
        clipView.insertSubview(playerView, at: 1)
        playerView.play(videoURL, seconds: AppDefaults.recapClipDuration, isMuted: true)
        self.playerView = playerView
    }

    // Dùng khi xuất video, thay cho bộ phát
    func showVideoFrame(_ image: CGImage) {
        imageView.image = UIImage(cgImage: image)
    }

    // Trả bộ phát lại cho máy khi đã qua nơi này
    func unloadVideo() {
        isPlaying = false
        playerView?.stop()
        playerView?.removeFromSuperview()
        playerView = nil
    }
}
