import Combine
import UIKit

final class PlaceEditViewController: UIViewController {

    @IBOutlet private weak var fieldStackView: UIStackView!
    @IBOutlet private weak var nameField: UITextField!
    @IBOutlet private weak var dayStripView: DayStripView!
    @IBOutlet private weak var timeView: UIView!
    @IBOutlet private weak var timeTitleLabel: UILabel!
    @IBOutlet private weak var earlierButton: UIButton!
    @IBOutlet private weak var timeLabel: UILabel!
    @IBOutlet private weak var laterButton: UIButton!
    @IBOutlet private weak var tipField: UITextField!
    @IBOutlet private weak var stayView: SwitchRowView!
    @IBOutlet private weak var removeButton: UIButton!
    @IBOutlet private weak var doneButton: UIButton!

    private let viewModel: PlaceEditViewModel
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: PlaceEditViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "PlaceEditViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpFields()
        setUpButtons()
        bindViewModel()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        stayView.updateThumb()
    }

    // MARK: - Actions

    @IBAction private func nameChanged() {
        viewModel.name = nameField.text ?? ""
    }

    @IBAction private func tipChanged() {
        viewModel.tip = tipField.text ?? ""
    }

    @IBAction private func earlierButtonTapped() {
        viewModel.changeTime(isLater: false)
    }

    @IBAction private func laterButtonTapped() {
        viewModel.changeTime(isLater: true)
    }

    @IBAction private func removeButtonTapped() {
        view.endEditing(true)
        viewModel.remove()
    }

    @IBAction private func doneButtonTapped() {
        view.endEditing(true)
        viewModel.done()
    }

    // MARK: - Setup

    private func setUpFields() {
        nameField.font = AppFont.bold(26)
        nameField.text = viewModel.name
        nameField.accessibilityLabel = "Tên nơi"
        nameField.delegate = self
        tipField.font = AppFont.regular(17)
        tipField.text = viewModel.tip
        tipField.backgroundColor = .card
        tipField.layer.cornerRadius = 24
        tipField.setPadding(18)
        tipField.accessibilityLabel = "Lời dặn cho cả nhóm"
        tipField.delegate = self
        timeView.layer.cornerRadius = 24
        timeTitleLabel.font = AppFont.regular(17)
        timeLabel.font = AppFont.mono(19)
        fieldStackView.setCustomSpacing(12, after: nameField)
        fieldStackView.setCustomSpacing(10, after: dayStripView)
        stayView.configure(title: "Đây là chỗ ở", hint: "Ẩn khỏi hồi ức và link xem", isOn: viewModel.isStay) { [weak self] in
            self?.view.endEditing(true)
            self?.viewModel.isStay = $0
        }
    }

    private func setUpButtons() {
        dayStripView.isHidden = viewModel.days.isEmpty
        dayStripView.onPick = { [weak self] in self?.viewModel.pick($0) }
        earlierButton.configuration = .circle(symbol: "minus")
        earlierButton.accessibilityLabel = "Sớm hơn 15 phút"
        laterButton.configuration = .circle(symbol: "plus")
        laterButton.accessibilityLabel = "Trễ hơn 15 phút"
        removeButton.configuration = .capsule(title: "Bỏ nơi này", background: .card, foreground: .danger)
        removeButton.configuration?.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 18, bottom: 0, trailing: 18)
        removeButton.setContentHuggingPriority(.required, for: .horizontal)
        removeButton.setContentCompressionResistancePriority(.required, for: .horizontal)
        doneButton.configuration = .capsule(title: "Xong")
    }

    // MARK: - Binding

    private func bindViewModel() {
        viewModel.$day
            .sink { [weak self] day in
                guard let self else { return }
                dayStripView.configure(days: viewModel.days, selected: day, background: .card)
            }
            .store(in: &cancellables)

        viewModel.$minute
            .sink { [weak self] minute in
                self?.timeLabel.text = minute.map(Place.timeText) ?? "--:--"
                self?.timeLabel.accessibilityLabel = minute.map(Place.timeText) ?? "Chưa hẹn giờ"
            }
            .store(in: &cancellables)
    }
}

// MARK: - UITextFieldDelegate

extension PlaceEditViewController: UITextFieldDelegate {

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
    }

    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        guard textField === tipField, textField.markedTextRange == nil,
              let text = textField.text, let range = Range(range, in: text) else { return true }
        return string.isEmpty || text.replacingCharacters(in: range, with: string).count <= AppDefaults.tipMaxLength
    }
}
