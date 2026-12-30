import Combine
import UIKit

final class HomeViewController: UIViewController {

    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var addButton: UIButton!
    @IBOutlet private weak var emptyView: UIView!
    @IBOutlet private weak var emptyCardView: UIView!
    @IBOutlet private weak var emptyGradientView: GradientView!
    @IBOutlet private weak var emptyTitleLabel: UILabel!
    @IBOutlet private weak var emptySubtitleLabel: UILabel!
    @IBOutlet private weak var createButton: UIButton!
    @IBOutlet private weak var pasteButton: UIButton!
    @IBOutlet private weak var statusLabel: UILabel!
    @IBOutlet private weak var tripsView: UIView!
    @IBOutlet private weak var featuredView: FeaturedTripView!
    @IBOutlet private weak var thumbnailStackView: UIStackView!
    @IBOutlet private weak var cameraButton: CameraButton!

    private let viewModel: HomeViewModel
    private lazy var ambientView = addAmbientView()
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

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        viewModel.refresh()
    }

    // MARK: - Actions

    @IBAction private func createButtonTapped() {
        viewModel.createTrip()
    }

    @IBAction private func pasteButtonTapped() {
        viewModel.pasteInvite(UIPasteboard.general.string)
    }

    @IBAction private func cameraButtonTapped() {
        viewModel.openCamera()
    }

    // MARK: - Setup

    private func setUpViews() {
        titleLabel.setTitle("Journus", size: 27, tracking: -0.05)
        addButton.configuration = .circle(symbol: "plus", pointSize: 21)
        addButton.accessibilityLabel = "Tạo chuyến mới"

        emptyCardView.layer.cornerRadius = 40
        let night = UIColor(red: 8 / 255, green: 8 / 255, blue: 20 / 255, alpha: 1)
        emptyGradientView.configure([
            (night.withAlphaComponent(0.78), 0),
            (night.withAlphaComponent(0.6), 0.55),
            (night.withAlphaComponent(0), 1)
        ])
        emptyTitleLabel.setTitle("Chuyến đầu tiên\nđi đâu?", size: 36)
        emptySubtitleLabel.font = AppFont.regular(17)
        createButton.configuration = .capsule(title: "Tạo chuyến")
        pasteButton.configuration = .softCapsule(title: "Dán link mời")
        statusLabel.font = AppFont.regular(15)
    }

    // MARK: - Trips

    private func show(_ items: [HomeViewModel.Item]) {
        emptyView.isHidden = !items.isEmpty
        tripsView.isHidden = items.isEmpty
        addButton.isHidden = items.isEmpty
        ambientView.configure(with: items.isEmpty ? .sampleCamp : items.first?.cover)
        guard let featured = items.first else { return }

        featuredView.configure(with: featured)
        featuredView.onTap = { [weak self] in self?.viewModel.openTrip(featured.trip) }
        featuredView.onHold = { [weak self] in self?.viewModel.exitTrip(featured.trip) }

        thumbnailStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for item in items.dropFirst() {
            let thumbnail = TripThumbnailView(item: item)
            thumbnail.onTap = { [weak self] in self?.viewModel.openTrip(item.trip) }
            thumbnail.onHold = { [weak self] in self?.viewModel.exitTrip(item.trip) }
            thumbnailStackView.addArrangedSubview(thumbnail)
        }
    }

    // MARK: - Binding

    private func bindViewModel() {
        viewModel.$items
            .sink { [weak self] in self?.show($0) }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)
            .merge(with: NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification))
            .sink { [weak self] _ in self?.viewModel.refresh() }
            .store(in: &cancellables)

        viewModel.$inviteStatus
            .sink { [weak self] in self?.statusLabel.text = $0 }
            .store(in: &cancellables)
    }
}
