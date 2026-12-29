import Combine
import UIKit

final class TripPlanViewController: UIViewController {

    @IBOutlet private weak var numberLabel: UILabel!
    @IBOutlet private weak var captionLabel: UILabel!
    @IBOutlet private weak var dateControl: UIControl!
    @IBOutlet private weak var dateTitleLabel: UILabel!
    @IBOutlet private weak var dateLabel: UILabel!
    @IBOutlet private weak var dateArrowView: UIImageView!
    @IBOutlet private weak var addButton: UIButton!
    @IBOutlet private weak var inviteButton: UIButton!

    private let viewModel: TripPlanViewModel
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: TripPlanViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "TripPlanViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpViews()
        viewModel.$trip
            .compactMap { $0 }
            .sink { [weak self] in self?.show($0) }
            .store(in: &cancellables)
    }

    // MARK: - Actions

    @IBAction private func dateControlTapped() {
        viewModel.pickDates()
    }

    @IBAction private func addButtonTapped() {
        viewModel.addPlace()
    }

    @IBAction private func inviteButtonTapped() {
        viewModel.inviteFriends()
    }

    // MARK: - Setup

    private func setUpViews() {
        captionLabel.font = AppFont.semibold(22)
        dateControl.layer.cornerRadius = 22
        dateControl.isAccessibilityElement = true
        dateControl.accessibilityLabel = "Ngày đi, chưa chốt"
        dateTitleLabel.font = AppFont.regular(17)
        dateLabel.font = AppFont.semibold(17)
        inviteButton.configuration = .capsule(title: "Rủ bạn", background: .white, foreground: .ink, symbol: "person.2")
    }

    private func show(_ trip: Trip) {
        let countdown = viewModel.countdown(for: trip)
        numberLabel.setTitle(countdown?.number ?? "", font: AppFont.mono(150), tracking: -0.08)
        captionLabel.text = countdown?.caption
        addButton.configuration = .capsule(title: viewModel.addTitle(for: trip), symbol: "plus")
        dateControl.isHidden = countdown != nil

        let canPick = viewModel.canPickDates(of: trip)
        dateControl.isEnabled = canPick
        dateControl.accessibilityTraits = canPick ? .button : .staticText
        dateArrowView.isHidden = !canPick
    }
}
