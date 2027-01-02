import Combine
import UIKit

final class AccountViewController: UIViewController {

    @IBOutlet private weak var backButton: UIButton!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var scrollView: UIScrollView!
    @IBOutlet private weak var profileCardView: UIView!
    @IBOutlet private weak var avatarView: AvatarView!
    @IBOutlet private weak var nameField: UITextField!
    @IBOutlet private weak var providerLabel: UILabel!
    @IBOutlet private weak var notificationTitleLabel: UILabel!
    @IBOutlet private weak var switchesCardView: UIView!
    @IBOutlet private weak var switchStackView: UIStackView!
    @IBOutlet private weak var linksCardView: UIView!
    @IBOutlet private weak var linkStackView: UIStackView!
    @IBOutlet private weak var signOutButton: UIButton!
    @IBOutlet private weak var deleteButton: UIButton!

    private let viewModel: AccountViewModel
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: AccountViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "AccountViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        addAmbientView().configure(with: .sampleCamp)
        setUpProfile()
        setUpSwitches()
        setUpLinks()
        setUpButtons()
        bindViewModel()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        switchStackView.arrangedSubviews.forEach { ($0 as? SwitchRowView)?.updateThumb() }
    }

    // MARK: - Actions

    @IBAction private func backButtonTapped() {
        view.endEditing(true)
        viewModel.close()
    }

    @IBAction private func signOutButtonTapped() {
        view.endEditing(true)
        viewModel.signOut()
    }

    @IBAction private func deleteButtonTapped() {
        view.endEditing(true)
        viewModel.deleteAccount()
    }

    // MARK: - Setup

    private func setUpProfile() {
        backButton.configuration = .circle(symbol: "chevron.left")
        backButton.accessibilityLabel = "Quay lại"
        titleLabel.font = AppFont.semibold(17)
        profileCardView.applyCardStyle(cornerRadius: 34)
        avatarView.isAccessibilityElement = false
        nameField.font = AppFont.bold(25)
        nameField.attributedPlaceholder = NSAttributedString(string: "Tên của bạn", attributes: [.foregroundColor: UIColor.textSecondary])
        nameField.accessibilityLabel = "Tên của bạn"
        nameField.delegate = self
        providerLabel.font = AppFont.regular(15)
        providerLabel.text = viewModel.providerText
        scrollView.keyboardDismissMode = .onDrag
    }

    private func setUpSwitches() {
        notificationTitleLabel.font = AppFont.medium(15)
        notificationTitleLabel.accessibilityTraits = .header
        switchesCardView.applyCardStyle(cornerRadius: 34)
        for (index, topic) in NotificationTopic.allCases.enumerated() {
            let row = SwitchRowView()
            row.configure(title: topic.title, hint: topic.hint, isOn: viewModel.isOn(topic)) { [weak self] in
                self?.viewModel.set(topic, isOn: $0)
            }
            if index > 0 { row.addTopLine() }
            switchStackView.addArrangedSubview(row)
        }
    }

    private func setUpLinks() {
        linksCardView.applyCardStyle(cornerRadius: 34)
        let links: [(title: String, detail: String?, onTap: () -> Void)] = [
            (LegalData.Document.terms.title, nil, { [viewModel] in viewModel.openLegal(.terms) }),
            (LegalData.Document.privacy.title, nil, { [viewModel] in viewModel.openLegal(.privacy) }),
            ("Liên hệ", viewModel.contactText, { [viewModel] in viewModel.contact() })
        ]
        for (index, link) in links.enumerated() {
            let row = LinkRowView(title: link.title, detail: link.detail, onTap: link.onTap)
            if index > 0 { row.addTopLine() }
            linkStackView.addArrangedSubview(row)
        }
    }

    private func setUpButtons() {
        signOutButton.configuration = .softCapsule(title: "Đăng xuất")
        deleteButton.configuration = .softCapsule(title: "Xoá tài khoản")
        deleteButton.configuration?.baseForegroundColor = .danger
        for button in [signOutButton, deleteButton] {
            button?.configuration?.baseBackgroundColor = .card
        }
    }

    // MARK: - Binding

    private func bindViewModel() {
        viewModel.$name
            .sink { [weak self] name in
                self?.nameField.text = name
                self?.avatarView.configure(initial: name.isEmpty ? "?" : name.prefix(1).uppercased())
            }
            .store(in: &cancellables)
    }
}

// MARK: - UITextFieldDelegate

extension AccountViewController: UITextFieldDelegate {

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
    }

    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        guard textField.markedTextRange == nil, let text = textField.text, let range = Range(range, in: text) else { return true }
        return string.isEmpty || text.replacingCharacters(in: range, with: string).count <= AppDefaults.displayNameMaxLength
    }

    func textFieldDidEndEditing(_ textField: UITextField) {
        viewModel.rename(to: textField.text ?? "")
    }
}
