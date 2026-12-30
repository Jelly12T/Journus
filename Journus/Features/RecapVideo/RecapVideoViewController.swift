import Combine
import UIKit

final class RecapVideoViewController: UIViewController {

    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var subtitleLabel: UILabel!
    @IBOutlet private weak var closeButton: UIButton!
    @IBOutlet private weak var progressView: UIProgressView!
    @IBOutlet private weak var progressLabel: UILabel!
    @IBOutlet private weak var noteLabel: UILabel!

    private let viewModel: RecapVideoViewModel
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: RecapVideoViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "RecapVideoViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpViews()
        bindViewModel()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UIApplication.shared.isIdleTimerDisabled = true
        viewModel.start()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        UIApplication.shared.isIdleTimerDisabled = false
        viewModel.stop()
    }

    // MARK: - Actions

    @IBAction private func closeButtonTapped() {
        viewModel.close()
    }

    // MARK: - Setup

    private func setUpViews() {
        titleLabel.font = AppFont.bold(18)
        titleLabel.text = viewModel.title
        subtitleLabel.font = AppFont.regular(15)
        subtitleLabel.text = viewModel.subtitle
        closeButton.configuration = .circle(symbol: "xmark", background: .soft)
        closeButton.accessibilityLabel = "Dừng làm video"
        progressView.progressTintColor = .brand
        progressView.trackTintColor = .soft
        progressView.layer.cornerRadius = 3
        progressView.clipsToBounds = true
        progressLabel.font = .monospacedDigitSystemFont(ofSize: 17, weight: .regular)
        noteLabel.font = AppFont.regular(15)
        noteLabel.text = "Giữ app mở tới khi xong nhé."
    }

    // MARK: - Binding

    private func bindViewModel() {
        viewModel.$progress
            .sink { [weak self] progress in
                guard let self else { return }
                progressView.progress = Float(progress)
                progressLabel.text = viewModel.progressText(progress)
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)
            .sink { [weak self] _ in self?.viewModel.pause() }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)
            .sink { [weak self] _ in self?.viewModel.start() }
            .store(in: &cancellables)
    }
}
