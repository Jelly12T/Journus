import Combine
import UIKit

final class RecapViewController: UIViewController {

    @IBOutlet private weak var stageView: RecapStageView!
    @IBOutlet private weak var closeButton: UIButton!
    @IBOutlet private weak var clockView: UIView!
    @IBOutlet private weak var clockLabel: UILabel!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var barView: UIView!
    @IBOutlet private weak var distanceStackView: UIStackView!
    @IBOutlet private weak var aboutLabel: UILabel!
    @IBOutlet private weak var distanceLabel: UILabel!
    @IBOutlet private weak var kilometerLabel: UILabel!
    @IBOutlet private weak var countLabel: UILabel!
    @IBOutlet private weak var photoLabel: UILabel!
    @IBOutlet private weak var trackView: RecapTrackView!
    @IBOutlet private weak var playButton: UIButton!
    @IBOutlet private weak var finishView: UIView!
    @IBOutlet private weak var statStackView: UIStackView!
    @IBOutlet private weak var replayButton: UIButton!
    @IBOutlet private weak var loadingView: UIActivityIndicatorView!
    @IBOutlet private weak var failedLabel: UILabel!

    private let viewModel: RecapViewModel
    private let titleMask = CALayer()
    private var scene: RecapScene?
    private var displayLink: CADisplayLink?
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: RecapViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "RecapViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        addAmbientView().configure(with: viewModel.cover)
        setUpViews()
        bindViewModel()
        viewModel.load(autoplays: !UIAccessibility.isReduceMotionEnabled)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        viewModel.pause()
        stageView.stopVideos()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        showFrame()
    }

    // MARK: - Actions

    @IBAction private func closeButtonTapped() {
        viewModel.close()
    }

    @IBAction private func playButtonTapped() {
        viewModel.togglePlay()
    }

    @IBAction private func replayButtonTapped() {
        viewModel.replay()
    }

    @objc private func stageTapped() {
        viewModel.togglePlay()
    }

    // MARK: - Setup

    private func setUpViews() {
        closeButton.configuration = .circle(symbol: "xmark", background: .soft)
        closeButton.accessibilityLabel = "Đóng hồi ức"
        clockView.layer.cornerRadius = 19
        clockLabel.font = AppFont.mono(18)
        titleLabel.setTitle(viewModel.tripName, size: 44, tracking: -0.045)
        titleMask.backgroundColor = UIColor.black.cgColor
        titleLabel.layer.mask = titleMask
        aboutLabel.font = AppFont.medium(16)
        distanceLabel.font = .monospacedDigitSystemFont(ofSize: 38, weight: .bold)
        kilometerLabel.font = AppFont.medium(16)
        countLabel.font = .monospacedDigitSystemFont(ofSize: 24, weight: .bold)
        photoLabel.font = AppFont.medium(16)
        failedLabel.font = AppFont.regular(17)
        replayButton.configuration = .capsule(title: "Xem lại", symbol: "arrow.counterclockwise")
        [clockView, titleLabel, barView, finishView].forEach { $0?.alpha = 0 }
        stageView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(stageTapped)))
        trackView.addAction(UIAction { [weak self] _ in self?.viewModel.beginSeek() }, for: .editingDidBegin)
        trackView.addAction(UIAction { [weak self] _ in self?.viewModel.endSeek() }, for: .editingDidEnd)
        trackView.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            viewModel.seek(to: trackView.progress)
        }, for: .valueChanged)
    }

    // MARK: - Content

    private func show(_ state: RecapViewModel.State) {
        var isLoading = false
        failedLabel.isHidden = true
        switch state {
        case .loading:
            isLoading = true
        case .failed:
            failedLabel.isHidden = false
        case .ready(let scene):
            self.scene = scene
            stageView.configure(with: scene)
            trackView.configure(marks: scene.director.stopMarks)
            distanceStackView.isHidden = scene.path == nil
            showStats(viewModel.stats(of: scene))
            clockView.alpha = 1
        }
        isLoading ? loadingView.startAnimating() : loadingView.stopAnimating()
    }

    private func showStats(_ stats: [RecapViewModel.Stat]) {
        statStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for stat in stats {
            let valueLabel = UILabel()
            valueLabel.setTitle(stat.value, size: 26, tracking: -0.03)
            let nameLabel = UILabel()
            nameLabel.text = stat.title
            nameLabel.font = AppFont.regular(14)
            nameLabel.textColor = .textSecondary
            let column = UIStackView(arrangedSubviews: [valueLabel, nameLabel])
            column.axis = .vertical
            column.spacing = 2
            column.isAccessibilityElement = true
            column.accessibilityLabel = "\(stat.value.replacingOccurrences(of: "~", with: "khoảng ")) \(stat.title)"
            statStackView.addArrangedSubview(column)
        }
    }

    private func showFrame() {
        guard let scene else { return }
        let frame = scene.director.frame(at: viewModel.time)
        stageView.show(frame, isPlaying: viewModel.isPlaying)
        trackView.progress = viewModel.progress
        clockLabel.text = viewModel.clockText(of: frame.date)
        countLabel.text = "\(frame.photoCount)"
        if let path = scene.path { distanceLabel.text = viewModel.kilometersText(at: frame.distance, of: path) }
        showOverlays(frame)
    }

    // Đầu và cuối hiện tên chuyến, ở giữa hiện thanh thời gian
    private func showOverlays(_ frame: RecapFrame) {
        var title: CGFloat = 0
        var written: CGFloat = 1
        var bar: CGFloat = 1
        var finish: CGFloat = 0
        if frame.step == .intro {
            title = 1 - ((frame.elapsed - 1.35) / 0.6).eased
            written = frame.elapsed.clamped
            bar = ((frame.elapsed - 1.3) / 0.7).eased
        } else if frame.step == .end {
            title = ((frame.progress - 0.45) / 0.4).eased
            written = ((frame.progress - 0.45) / 0.5).clamped
            bar = 1 - (frame.progress / 0.35).eased
            finish = ((frame.progress - 0.5) / 0.4).eased
        }
        titleLabel.alpha = title
        barView.alpha = bar
        barView.isUserInteractionEnabled = bar > 0.5
        finishView.alpha = finish
        finishView.isUserInteractionEnabled = finish > 0.5
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        titleMask.frame = titleLabel.bounds.insetBy(dx: 0, dy: -10)
        titleMask.frame.size.width *= written
        CATransaction.commit()
    }

    // MARK: - Playback

    private func showPlaying(_ isPlaying: Bool) {
        playButton.configuration = .circle(symbol: isPlaying ? "pause.fill" : "play.fill", pointSize: 22, background: .ink, foreground: .onInk)
        playButton.accessibilityLabel = isPlaying ? "Tạm dừng" : "Phát tiếp"
        UIApplication.shared.isIdleTimerDisabled = isPlaying
        displayLink?.invalidate()
        displayLink = nil
        if isPlaying {
            let link = CADisplayLink(target: self, selector: #selector(step))
            link.add(to: .main, forMode: .common)
            displayLink = link
        }
        showFrame()
    }

    @objc private func step(_ link: CADisplayLink) {
        viewModel.tick(min(0.05, link.targetTimestamp - link.timestamp))
    }

    // MARK: - Binding

    private func bindViewModel() {
        viewModel.$state
            .receive(on: RunLoop.main)
            .sink { [weak self] in self?.show($0) }
            .store(in: &cancellables)

        viewModel.$isPlaying
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] in self?.showPlaying($0) }
            .store(in: &cancellables)

        viewModel.$time
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.showFrame() }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)
            .sink { [weak self] _ in self?.viewModel.pause() }
            .store(in: &cancellables)
    }
}
