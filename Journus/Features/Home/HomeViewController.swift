import Combine
import UIKit

final class HomeViewController: UIViewController {

    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var firstTripView: FirstTripView!
    @IBOutlet private weak var pasteButton: UIButton!
    @IBOutlet private weak var statusLabel: UILabel!
    @IBOutlet private weak var tripsButton: UIButton!
    @IBOutlet private weak var cameraButton: UIButton!
    @IBOutlet private weak var recapButton: UIButton!

    private let viewModel: HomeViewModel
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: HomeViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "HomeViewController", bundle: nil)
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

    // MARK: - Actions

    @IBAction private func pasteButtonTapped() {
        viewModel.pasteInvite(UIPasteboard.general.string)
    }

    @IBAction private func cameraButtonTapped() {
        viewModel.openCamera()
    }

    @IBAction private func recapButtonTapped() {
        viewModel.openRecap()
    }

    // MARK: - Setup

    private func setUpViews() {
        titleLabel.font = AppFont.heavy(30)
        statusLabel.font = AppFont.regular(14)
        firstTripView.onTap = { [weak self] in self?.viewModel.createTrip() }

        pasteButton.configuration = .capsule(
            title: "Dán link mời",
            font: AppFont.semibold(16),
            background: .sky,
            foreground: .ink,
            image: UIImage(systemName: "link")
        )
        cameraButton.configuration = .circle(symbol: "camera", pointSize: 24, background: .brand, foreground: .white)
        cameraButton.accessibilityLabel = "Chụp ảnh"
        setTab(tripsButton, title: "Chuyến đi", isSelected: true)
        setTab(recapButton, title: "Hồi ức", isSelected: false)
    }

    private func setTab(_ button: UIButton, title: String, isSelected: Bool) {
        var configuration = UIButton.Configuration.plain()
        let font = isSelected ? AppFont.semibold(15) : AppFont.medium(15)
        configuration.attributedTitle = AttributedString(title, attributes: AttributeContainer([.font: font]))
        configuration.baseForegroundColor = isSelected ? .ink : .textSecondary
        button.configuration = configuration
        if isSelected { button.accessibilityTraits.insert(.selected) }
    }

    // MARK: - Binding

    private func bindViewModel() {
        viewModel.$inviteStatus
            .sink { [weak self] in self?.statusLabel.text = $0 }
            .store(in: &cancellables)
    }
}
