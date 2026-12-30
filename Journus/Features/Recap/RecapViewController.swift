import Combine
import UIKit

final class RecapViewController: UIViewController {

    @IBOutlet private weak var stageView: RecapStageView!
    @IBOutlet private weak var closeButton: UIButton!
    @IBOutlet private weak var clockView: RecapClockView!
    @IBOutlet private weak var titleLabel: RecapTitleLabel!
    @IBOutlet private weak var barView: UIView!
    @IBOutlet private weak var numbersView: RecapNumbersView!
    @IBOutlet private weak var trackView: RecapTrackView!
    @IBOutlet private weak var playButton: UIButton!
    @IBOutlet private weak var shareIconButton: UIButton!
    @IBOutlet private weak var finishView: UIView!
    @IBOutlet private weak var statsView: RecapStatsView!
    @IBOutlet private weak var shareButton: UIButton!
    @IBOutlet private weak var replayButton: UIButton!
    @IBOutlet private weak var saveButton: UIButton!
    @IBOutlet private weak var loadingView: UIActivityIndicatorView!
    @IBOutlet private weak var failedLabel: UILabel!

    private let viewModel: RecapViewModel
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

    @IBAction private func shareButtonTapped() {
        viewModel.share()
    }

    @IBAction private func saveButtonTapped() {
        viewModel.saveVideo()
    }

    @objc private func stageTapped() {
        viewModel.togglePlay()
    }

    // MARK: - Setup

    private func setUpViews() {
        closeButton.configuration = .circle(symbol: "xmark", background: .soft)
        closeButton.accessibilityLabel = "Đóng hồi ức"
        titleLabel.setTitle(viewModel.tripName, size: 44, tracking: -0.045)
        failedLabel.font = AppFont.regular(17)
        shareIconButton.configuration = .circle(symbol: "square.and.arrow.up", pointSize: 20)
        shareIconButton.accessibilityLabel = "Chia sẻ"
        shareButton.configuration = .capsule(title: "Chia sẻ")
        replayButton.configuration = .circle(symbol: "arrow.counterclockwise", pointSize: 20, background: .soft)
        replayButton.accessibilityLabel = "Xem lại từ đầu"
        saveButton.configuration = .circle(symbol: "arrow.down.to.line", pointSize: 20, background: .soft)
        saveButton.accessibilityLabel = "Lưu video về máy"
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
            statsView.configure(with: scene.stats)
            clockView.alpha = 1
        }
        isLoading ? loadingView.startAnimating() : loadingView.stopAnimating()
    }

    private func showFrame() {
        guard let scene else { return }
        let frame = scene.director.frame(at: viewModel.time)
        stageView.show(frame, isPlaying: viewModel.isPlaying)
        trackView.progress = viewModel.progress
        clockView.text = scene.clockText(of: frame)
        numbersView.show(kilometers: scene.kilometersText(of: frame), photoCount: frame.photoCount)
        let overlay = frame.overlay
        titleLabel.alpha = overlay.title
        titleLabel.written = overlay.written
        barView.alpha = overlay.bar
        barView.isUserInteractionEnabled = overlay.bar > 0.5
        finishView.alpha = overlay.finish
        finishView.isUserInteractionEnabled = overlay.finish > 0.5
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
