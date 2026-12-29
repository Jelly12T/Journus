import Combine
import UIKit

final class TripPlanViewController: UIViewController {

    @IBOutlet private weak var emptyView: UIView!
    @IBOutlet private weak var numberLabel: UILabel!
    @IBOutlet private weak var captionLabel: UILabel!
    @IBOutlet private weak var dateControl: UIControl!
    @IBOutlet private weak var dateTitleLabel: UILabel!
    @IBOutlet private weak var dateLabel: UILabel!
    @IBOutlet private weak var dateArrowView: UIImageView!
    @IBOutlet private weak var addButton: UIButton!
    @IBOutlet private weak var inviteButton: UIButton!
    @IBOutlet private weak var listView: UIView!
    @IBOutlet private weak var dayStripView: DayStripView!
    @IBOutlet private weak var tableView: UITableView!
    @IBOutlet private weak var tableTopConstraint: NSLayoutConstraint!
    @IBOutlet private weak var noneLabel: UILabel!
    @IBOutlet private weak var fadeView: GradientView!
    @IBOutlet private weak var undoView: UIView!
    @IBOutlet private weak var undoLabel: UILabel!
    @IBOutlet private weak var undoButton: UIButton!

    private let viewModel: TripPlanViewModel
    private var rows: [PlanRow] = []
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
        setUpList()
        bindViewModel()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        viewModel.start()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        viewModel.stop()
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

    @IBAction private func undoButtonTapped() {
        viewModel.undoRemove()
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

    private func setUpList() {
        dayStripView.onPick = { [weak self] in self?.viewModel.select($0) }
        tableView.register(NextPlaceCell.self, forCellReuseIdentifier: NextPlaceCell.reuseID)
        tableView.register(PlaceRowCell.self, forCellReuseIdentifier: PlaceRowCell.reuseID)
        tableView.dataSource = self
        // Chừa chỗ cho nút máy ảnh
        tableView.contentInset.bottom = 130
        noneLabel.font = AppFont.regular(17)
        fadeView.configure(from: .background.withAlphaComponent(0), to: .background, end: 0.62)
        undoView.layer.cornerRadius = 28
        undoLabel.font = AppFont.regular(16)
        undoButton.configuration = .text("Hoàn tác", foreground: .stamp)
    }

    // MARK: - Content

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

    private func show(_ days: [CalendarDay?]) {
        dayStripView.isHidden = days.isEmpty
        tableTopConstraint.constant = days.isEmpty ? 10 : 72
        dayStripView.configure(days: days, selected: viewModel.selectedDay)
    }

    private func show(_ rows: [PlanRow]) {
        self.rows = rows
        noneLabel.isHidden = !rows.isEmpty
        tableView.reloadData()
    }

    private func showUndo(for place: Place?) {
        undoView.isHidden = place == nil
        guard let place else { return }
        undoLabel.text = "Đã bỏ \(place.name)"
        UIAccessibility.post(notification: .announcement, argument: undoLabel.text)
    }

    // MARK: - Binding

    private func bindViewModel() {
        viewModel.$trip.compactMap { $0 }.sink { [weak self] in self?.show($0) }.store(in: &cancellables)
        viewModel.$days.sink { [weak self] in self?.show($0) }.store(in: &cancellables)
        viewModel.$rows.sink { [weak self] in self?.show($0) }.store(in: &cancellables)
        viewModel.$directionsTitle
            .sink { [weak self] title in
                self?.tableView.visibleCells.forEach { ($0 as? NextPlaceCell)?.showDirections(title) }
            }
            .store(in: &cancellables)
        viewModel.$removedPlace.sink { [weak self] in self?.showUndo(for: $0) }.store(in: &cancellables)
        viewModel.$isEmpty
            .sink { [weak self] isEmpty in
                self?.emptyView.isHidden = !isEmpty
                self?.listView.isHidden = isEmpty
            }
            .store(in: &cancellables)
    }
}

// MARK: - UITableViewDataSource

extension TripPlanViewController: UITableViewDataSource {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        rows.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let row = rows[indexPath.row]
        let id = row.isNext ? NextPlaceCell.reuseID : PlaceRowCell.reuseID
        let cell = tableView.dequeueReusableCell(withIdentifier: id, for: indexPath)
        if let cell = cell as? NextPlaceCell {
            cell.configure(with: row, directionsTitle: viewModel.directionsTitle)
            cell.onEdit = { [weak self] in self?.viewModel.edit(row.place) }
            cell.onDirections = { [weak self] in self?.viewModel.openDirections(to: row.place) }
        } else if let cell = cell as? PlaceRowCell {
            cell.configure(with: row) { [weak self] photo in await self?.viewModel.image(for: photo) }
            cell.onEdit = { [weak self] in self?.viewModel.edit(row.place) }
            cell.onOpenPhoto = { [weak self] in self?.viewModel.openPhoto($0) }
        }
        return cell
    }
}
