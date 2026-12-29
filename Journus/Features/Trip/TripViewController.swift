import Combine
import UIKit

final class TripViewController: UIViewController {

    @IBOutlet private weak var backButton: UIButton!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var infoButton: UIButton!
    @IBOutlet private weak var tabStackView: UIStackView!
    @IBOutlet private weak var containerView: UIView!
    @IBOutlet private weak var cameraButton: CameraButton!
    @IBOutlet private weak var addButton: UIButton!

    private let viewModel: TripViewModel
    private let tabs: [TripViewModel.Tab: UIViewController]
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: TripViewModel, tabs: [TripViewModel.Tab: UIViewController]) {
        self.viewModel = viewModel
        self.tabs = tabs
        super.init(nibName: "TripViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpViews()
        setUpTabs()
        bindViewModel()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        viewModel.didAppear()
    }

    // MARK: - Actions

    @IBAction private func backButtonTapped() {
        viewModel.close()
    }

    @IBAction private func infoButtonTapped() {
        viewModel.openInfo()
    }

    @IBAction private func cameraButtonTapped() {
        viewModel.openCamera()
    }

    @IBAction private func addButtonTapped() {
        viewModel.add()
    }

    // MARK: - Setup

    private func setUpViews() {
        titleLabel.font = AppFont.semibold(17)
        backButton.configuration = .circle(symbol: "chevron.left")
        backButton.accessibilityLabel = "Về các chuyến"
        infoButton.configuration = .circle(symbol: "ellipsis")
        infoButton.accessibilityLabel = "Thông tin chuyến"
        addButton.layer.shadowColor = UIColor.ink.cgColor
        addButton.layer.shadowOpacity = 0.1
        addButton.layer.shadowOffset = CGSize(width: 0, height: 4)
        addButton.layer.shadowRadius = 7
    }

    private func setUpTabs() {
        for tab in TripViewModel.Tab.allCases {
            let button = UIButton(primaryAction: UIAction { [weak self] _ in self?.viewModel.select(tab) })
            tabStackView.addArrangedSubview(button)
        }
    }

    // MARK: - Tabs

    private func show(_ tab: TripViewModel.Tab, hasPlaces: Bool) {
        for (button, item) in zip(tabStackView.arrangedSubviews, TripViewModel.Tab.allCases) {
            guard let button = button as? UIButton else { continue }
            var configuration = UIButton.Configuration.text(item.title, foreground: item == tab ? .ink : .textSecondary)
            configuration.attributedTitle?.font = AppFont.bold(19)
            configuration.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 8)
            button.configuration = configuration
            button.isSelected = item == tab
        }
        addButton.configuration = .capsule(
            title: tab.addTitle,
            font: AppFont.semibold(15),
            background: .white,
            foreground: .ink,
            symbol: tab.addSymbol
        )
        addButton.isHidden = tab == .plan && !hasPlaces
        embed(tabs[tab])
    }

    private func embed(_ child: UIViewController?) {
        guard let child, child.parent == nil else { return }
        for old in children {
            old.willMove(toParent: nil)
            old.view.removeFromSuperview()
            old.removeFromParent()
        }
        addChild(child)
        child.view.frame = containerView.bounds
        child.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        containerView.addSubview(child.view)
        child.didMove(toParent: self)
    }

    // MARK: - Binding

    private func bindViewModel() {
        viewModel.$name
            .sink { [weak self] in self?.titleLabel.text = $0 }
            .store(in: &cancellables)

        viewModel.$tab.combineLatest(viewModel.$hasPlaces)
            .sink { [weak self] in self?.show($0, hasPlaces: $1) }
            .store(in: &cancellables)
    }
}
