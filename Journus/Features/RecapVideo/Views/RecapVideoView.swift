import UIKit

// Khung hình của video: giống màn Hồi ức nhưng bỏ các nút
final class RecapVideoView: UIView {

    private let scene: RecapScene
    private let ambientView = AmbientView()
    private let stageView = RecapStageView()
    private let clockView = RecapClockView()
    private let titleLabel = RecapTitleLabel()
    private let barView = UIView()
    private let numbersView = RecapNumbersView()
    private let trackView = RecapTrackView()
    private let statsView = RecapStatsView()

    // Khung 9:16, phóng lên thành 1080 x 1920
    private static let canvasSize = CGSize(width: 405, height: 720)

    init(scene: RecapScene) {
        self.scene = scene
        super.init(frame: CGRect(origin: .zero, size: Self.canvasSize))
        // Không gắn vào màn hình nào nên phải tự nói nền tối và độ nét
        traitOverrides.userInterfaceStyle = .dark
        traitOverrides.displayScale = 3
        backgroundColor = .background
        setUp()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Setup

    private func setUp() {
        let width = bounds.width, height = bounds.height
        ambientView.frame = bounds
        stageView.frame = bounds
        stageView.barHeight = 172
        stageView.titleBottom = 150
        clockView.frame = CGRect(x: (width - 196) / 2, y: 36, width: 196, height: 38)
        titleLabel.frame = CGRect(x: 24, y: 87, width: width - 48, height: 53)
        barView.frame = CGRect(x: 28, y: height - 130, width: width - 56, height: 96)
        numbersView.frame = CGRect(x: 0, y: 0, width: barView.bounds.width, height: 46)
        trackView.frame = CGRect(x: 0, y: 52, width: barView.bounds.width, height: 44)
        statsView.frame = CGRect(x: 28, y: height - 98, width: width - 56, height: 50)
        [numbersView, trackView].forEach(barView.addSubview)
        [ambientView, stageView, clockView, titleLabel, barView, statsView].forEach(addSubview)
        titleLabel.setTitle(scene.recap.trip.name, size: 44, tracking: -0.045)
        trackView.configure(marks: scene.director.stopMarks)
        statsView.configure(with: scene.stats)
        stageView.configure(with: scene)
        sharpen(self)
    }

    private func sharpen(_ view: UIView) {
        view.contentScaleFactor = 3
        view.subviews.forEach(sharpen)
    }

    // MARK: - Content

    func showAmbient(of cover: UIImage?) async {
        ambientView.configure(with: cover)
        await ambientView.waitForTint()
    }

    func show(_ frame: RecapFrame, progress: CGFloat) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        stageView.show(frame, isPlaying: false)
        clockView.text = scene.clockText(of: frame)
        numbersView.show(kilometers: scene.kilometersText(of: frame), photoCount: frame.photoCount)
        trackView.progress = progress
        let overlay = frame.overlay
        titleLabel.alpha = overlay.title
        titleLabel.written = overlay.written
        barView.alpha = overlay.bar
        statsView.alpha = overlay.finish
        CATransaction.commit()
    }

    func showVideoFrame(_ image: CGImage, of photoID: UUID) {
        stageView.showVideoFrame(image, of: photoID)
    }
}
