import Combine
import UIKit

final class TripNewViewController: UIViewController {

    @IBOutlet private weak var closeButton: UIButton!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var nameField: UITextField!
    @IBOutlet private weak var dateControl: UIControl!
    @IBOutlet private weak var dateTitleLabel: UILabel!
    @IBOutlet private weak var dateLabel: UILabel!
    @IBOutlet private weak var errorLabel: UILabel!
    @IBOutlet private weak var createButton: UIButton!
    @IBOutlet private weak var createBottomConstraint: NSLayoutConstraint!

    private let viewModel: TripNewViewModel
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: TripNewViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "TripNewViewController", bundle: nil)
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

    @IBAction private func closeButtonTapped() {
        view.endEditing(true)
        viewModel.close()
    }

    @IBAction private func nameChanged() {
        limitNameLength()
        viewModel.name = nameField.text ?? ""
    }

    @IBAction private func dateControlTapped() {
        view.endEditing(true)
        viewModel.pickDates()
    }

    @IBAction private func createButtonTapped() {
        view.endEditing(true)
        viewModel.create()
    }

    private func limitNameLength() {
        guard nameField.markedTextRange == nil, let text = nameField.text else { return }
        if text.count > AppDefaults.tripNameMaxLength {
            nameField.text = String(text.prefix(AppDefaults.tripNameMaxLength))
        }
    }

    // MARK: - Setup

    private func setUpViews() {
        closeButton.configuration = .circle(symbol: "xmark")
        closeButton.accessibilityLabel = "Đóng"
        titleLabel.setTitle("Đi đâu?", size: 40)

        nameField.font = AppFont.semibold(22)
        nameField.backgroundColor = .white
        nameField.layer.cornerRadius = 22
        nameField.attributedPlaceholder = NSAttributedString(string: "Tên chuyến", attributes: [.foregroundColor: UIColor.textSecondary])
        nameField.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 20, height: 1))
        nameField.leftViewMode = .always
        nameField.rightView = UIView(frame: CGRect(x: 0, y: 0, width: 20, height: 1))
        nameField.rightViewMode = .always
        nameField.delegate = self

        dateControl.layer.cornerRadius = 22
        dateControl.isAccessibilityElement = true
        dateControl.accessibilityTraits = .button
        dateTitleLabel.font = AppFont.regular(17)
        dateLabel.font = AppFont.semibold(17)
        errorLabel.font = AppFont.semibold(16)
        createButton.configuration = .capsule(title: "Tạo chuyến")

        let tap = UITapGestureRecognizer(target: view, action: #selector(UIView.endEditing))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }

    // MARK: - Keyboard

    private func avoidKeyboard(_ notification: Notification) {
        guard let info = notification.userInfo,
              let screenFrame = info[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        let overlap = view.bounds.maxY - view.safeAreaInsets.bottom - view.convert(screenFrame, from: nil).minY
        createBottomConstraint.constant = max(10, overlap + 12)
        let duration = info[UIResponder.keyboardAnimationDurationUserInfoKey] as? TimeInterval ?? 0
        UIView.animate(withDuration: duration) { self.view.layoutIfNeeded() }
    }

    // MARK: - Binding

    private func bindViewModel() {
        NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)
            .sink { [weak self] in self?.avoidKeyboard($0) }
            .store(in: &cancellables)

        viewModel.$dates
            .sink { [weak self] dates in
                let text = dates?.text ?? "Chưa chốt"
                self?.dateLabel.text = text
                self?.dateControl.accessibilityLabel = "Ngày đi, \(text)"
            }
            .store(in: &cancellables)

        viewModel.$errorMessage
            .sink { [weak self] message in
                self?.errorLabel.text = message
                if let message {
                    UIAccessibility.post(notification: .announcement, argument: message)
                }
            }
            .store(in: &cancellables)

        viewModel.$isCreating
            .sink { [weak self] in self?.createButton.isUserInteractionEnabled = !$0 }
            .store(in: &cancellables)
    }
}

// MARK: - UITextFieldDelegate

extension TripNewViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
    }
}
