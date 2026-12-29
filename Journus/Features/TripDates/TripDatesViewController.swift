import Combine
import UIKit

final class TripDatesViewController: UIViewController {

    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var hintLabel: UILabel!
    @IBOutlet private weak var calendarContainerView: UIView!
    @IBOutlet private weak var doneButton: UIButton!
    @IBOutlet private weak var clearButton: UIButton!

    private let viewModel: TripDatesViewModel
    private let calendarView = UICalendarView()
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: TripDatesViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "TripDatesViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpViews()
        setUpCalendar()
        bindViewModel()
    }

    // MARK: - Actions

    @IBAction private func doneButtonTapped() {
        viewModel.done()
    }

    @IBAction private func clearButtonTapped() {
        viewModel.clear()
    }

    // MARK: - Setup

    private func setUpViews() {
        titleLabel.setTitle(titleLabel.text ?? "", size: 26, tracking: -0.03)
        hintLabel.font = AppFont.regular(16)
        doneButton.configuration = .capsule(title: "Xong")
        clearButton.configuration = .text("Chưa chốt ngày")
    }

    private func setUpCalendar() {
        var calendar = Calendar(identifier: .gregorian)
        // Tuần bắt đầu từ thứ Hai
        calendar.firstWeekday = 2
        calendarView.calendar = calendar
        calendarView.locale = Locale(identifier: "vi_VN")
        calendarView.tintColor = .ink
        calendarView.selectionBehavior = UICalendarSelectionMultiDate(delegate: self)
        calendarView.frame = calendarContainerView.bounds
        calendarView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        calendarContainerView.addSubview(calendarView)

        if let start = viewModel.start {
            calendarView.visibleDateComponents = DateComponents(calendar: calendar, year: start.year, month: start.month)
        }
    }

    // MARK: - Binding

    private func bindViewModel() {
        viewModel.$start.combineLatest(viewModel.$end)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.showSelection() }
            .store(in: &cancellables)
    }

    private func showSelection() {
        let selection = calendarView.selectionBehavior as? UICalendarSelectionMultiDate
        let dates = viewModel.selectedDays.map {
            DateComponents(calendar: calendarView.calendar, year: $0.year, month: $0.month, day: $0.day)
        }
        selection?.setSelectedDates(dates, animated: false)
        doneButton.isEnabled = viewModel.start != nil
        if viewModel.start != nil, viewModel.end == nil {
            hintLabel.text = "Chọn tiếp ngày về."
        } else {
            hintLabel.text = viewModel.range?.text ?? "Chọn ngày đi, rồi chọn ngày về."
        }
    }
}

// MARK: - UICalendarSelectionMultiDateDelegate

extension TripDatesViewController: UICalendarSelectionMultiDateDelegate {

    func multiDateSelection(_ selection: UICalendarSelectionMultiDate, didSelectDate dateComponents: DateComponents) {
        CalendarDay(dateComponents).map(viewModel.pick)
    }

    func multiDateSelection(_ selection: UICalendarSelectionMultiDate, didDeselectDate dateComponents: DateComponents) {
        CalendarDay(dateComponents).map(viewModel.pick)
    }
}
