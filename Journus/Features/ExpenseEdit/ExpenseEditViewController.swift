import Combine
import UIKit

final class ExpenseEditViewController: UIViewController {

    @IBOutlet private weak var closeButton: UIButton!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var deleteButton: UIButton!
    @IBOutlet private weak var scrollView: UIScrollView!
    @IBOutlet private weak var amountLabel: UILabel!
    @IBOutlet private weak var currencyLabel: UILabel!
    @IBOutlet private weak var titleField: UITextField!
    @IBOutlet private weak var splitControl: UIControl!
    @IBOutlet private weak var summaryLabel: UILabel!
    @IBOutlet private weak var shareLabel: UILabel!
    @IBOutlet private weak var arrowView: UIImageView!
    @IBOutlet private weak var peopleStackView: UIStackView!
    @IBOutlet private weak var payerTitleLabel: UILabel!
    @IBOutlet private weak var payersView: PeopleView!
    @IBOutlet private weak var sharerTitleLabel: UILabel!
    @IBOutlet private weak var sharersView: PeopleView!
    @IBOutlet private weak var footerStackView: UIStackView!
    @IBOutlet private weak var errorLabel: UILabel!
    @IBOutlet private weak var keypadView: KeypadView!
    @IBOutlet private weak var saveButton: UIButton!
    @IBOutlet private weak var readOnlyLabel: UILabel!

    private let viewModel: ExpenseEditViewModel
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: ExpenseEditViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "ExpenseEditViewController", bundle: nil)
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
        setUpMode()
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

    @IBAction private func closeButtonTapped() {
        viewModel.close()
    }

    @IBAction private func deleteButtonTapped() {
        viewModel.delete()
    }

    @IBAction private func titleChanged() {
        viewModel.title = titleField.text ?? ""
    }

    @IBAction private func splitControlTapped() {
        titleField.resignFirstResponder()
        viewModel.toggleOpen()
    }

    @IBAction private func saveButtonTapped() {
        viewModel.save()
    }

    // MARK: - Setup

    private func setUpViews() {
        closeButton.configuration = .circle(symbol: "xmark")
        closeButton.accessibilityLabel = "Đóng"
        deleteButton.configuration = .circle(symbol: "trash", foreground: .danger)
        deleteButton.accessibilityLabel = "Xoá khoản chi"
        titleLabel.font = AppFont.semibold(17)
        titleLabel.text = viewModel.screenTitle

        currencyLabel.font = AppFont.mono(32)
        titleField.font = AppFont.medium(17)
        titleField.applyCardStyle(cornerRadius: 28)
        titleField.setPadding(20)
        titleField.attributedPlaceholder = NSAttributedString(
            string: "Tiền gì? Bỏ trống cũng được",
            attributes: [.foregroundColor: UIColor.textSecondary]
        )
        titleField.accessibilityLabel = "Tên khoản chi"
        titleField.text = viewModel.title
        titleField.delegate = self

        splitControl.applyCardStyle(cornerRadius: 28)
        splitControl.isAccessibilityElement = true
        summaryLabel.font = AppFont.semibold(17)
        shareLabel.font = AppFont.regular(15)
        payerTitleLabel.font = AppFont.medium(15)
        payerTitleLabel.text = viewModel.payerTitle
        sharerTitleLabel.font = AppFont.medium(15)
        sharerTitleLabel.text = viewModel.sharerTitle
        payersView.onPick = { [weak self] in self?.viewModel.pickPayer($0) }
        sharersView.onPick = { [weak self] in self?.viewModel.toggleSharer($0) }

        errorLabel.font = AppFont.semibold(16)
        keypadView.onKey = { [weak self] in self?.viewModel.type($0) }
        keypadView.onDelete = { [weak self] in self?.viewModel.deleteDigit() }
        saveButton.configuration = .capsule(title: "Lưu")
        readOnlyLabel.font = AppFont.regular(16)
        scrollView.keyboardDismissMode = .onDrag
        footerStackView.setCustomSpacing(16, after: keypadView)
        peopleStackView.setCustomSpacing(24, after: payersView)
        peopleStackView.isLayoutMarginsRelativeArrangement = true
        peopleStackView.directionalLayoutMargins.top = 14
    }

    private func setUpMode() {
        let isReadOnly = viewModel.mode == .readOnly
        deleteButton.isHidden = viewModel.mode != .edit
        titleField.isUserInteractionEnabled = !isReadOnly
        splitControl.isUserInteractionEnabled = !isReadOnly
        splitControl.accessibilityTraits = isReadOnly ? .staticText : .button
        peopleStackView.isUserInteractionEnabled = !isReadOnly
        arrowView.isHidden = isReadOnly
        footerStackView.isHidden = isReadOnly
        readOnlyLabel.isHidden = !isReadOnly
        readOnlyLabel.text = isReadOnly ? viewModel.readOnlyHint : nil
    }

    // MARK: - Content

    private func show(_ content: ExpenseEditViewModel.Content) {
        // Từ 10 triệu trở lên thì chữ nhỏ lại cho vừa một dòng
        let size: CGFloat = content.amount.count > 9 ? 46 : 58
        amountLabel.setTitle(content.amount, font: AppFont.mono(size), tracking: -0.07)
        amountLabel.accessibilityLabel = "Số tiền \(content.amount) đồng"
        summaryLabel.text = content.summary
        shareLabel.text = content.share
        shareLabel.isHidden = content.share.isEmpty
        splitControl.accessibilityLabel = [content.summary, content.share].filter { !$0.isEmpty }.joined(separator: ", ")
        arrowView.image = UIImage(systemName: content.isOpen ? "chevron.up" : "chevron.down")
        payersView.configure(with: content.payers)
        sharersView.configure(with: content.sharers)
        peopleStackView.isHidden = !content.isOpen
        keypadView.isHidden = content.isOpen
    }

    private func showError(_ message: String?) {
        errorLabel.text = message
        guard let message else { return }
        UIAccessibility.post(notification: .announcement, argument: message)
    }

    // MARK: - Binding

    private func bindViewModel() {
        viewModel.$content.compactMap { $0 }.sink { [weak self] in self?.show($0) }.store(in: &cancellables)
        viewModel.$errorMessage.sink { [weak self] in self?.showError($0) }.store(in: &cancellables)
    }
}

// MARK: - UITextFieldDelegate

extension ExpenseEditViewController: UITextFieldDelegate {

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
    }

    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        guard textField.markedTextRange == nil, let text = textField.text, let range = Range(range, in: text) else { return true }
        return string.isEmpty || text.replacingCharacters(in: range, with: string).count <= AppDefaults.expenseTitleMaxLength
    }
}
