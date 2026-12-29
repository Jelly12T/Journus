import Combine
import UIKit

final class PhotoCommentsViewController: UIViewController {

    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var tableView: UITableView!
    @IBOutlet private weak var emptyLabel: UILabel!
    @IBOutlet private weak var commentField: UITextField!
    @IBOutlet private weak var sendButton: UIButton!
    @IBOutlet private weak var fieldBottomConstraint: NSLayoutConstraint!

    private let viewModel: PhotoCommentsViewModel
    private var items: [PhotoCommentsViewModel.Item] = []
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: PhotoCommentsViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "PhotoCommentsViewController", bundle: nil)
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

    @IBAction private func sendButtonTapped() {
        send()
    }

    private func send() {
        if viewModel.send(commentField.text ?? "") {
            commentField.text = nil
        }
    }

    // MARK: - Setup

    private func setUpViews() {
        titleLabel.setTitle("Bình luận", size: 26, tracking: -0.03)
        emptyLabel.font = AppFont.regular(17)
        tableView.register(CommentCell.self, forCellReuseIdentifier: CommentCell.reuseID)
        tableView.dataSource = self
        tableView.allowsSelection = false
        tableView.keyboardDismissMode = .interactive

        commentField.font = AppFont.regular(17)
        commentField.backgroundColor = .background
        commentField.layer.cornerRadius = 26
        commentField.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 20, height: 1))
        commentField.leftViewMode = .always
        commentField.rightView = UIView(frame: CGRect(x: 0, y: 0, width: 20, height: 1))
        commentField.rightViewMode = .always
        commentField.accessibilityLabel = "Viết bình luận"
        commentField.delegate = self
        sendButton.configuration = .circle(symbol: "arrow.up", background: .ink, foreground: .white)
        sendButton.accessibilityLabel = "Gửi bình luận"
    }

    // MARK: - Keyboard

    private func avoidKeyboard(_ notification: Notification) {
        guard let info = notification.userInfo,
              let screenFrame = info[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        let overlap = view.bounds.maxY - view.safeAreaInsets.bottom - view.convert(screenFrame, from: nil).minY
        fieldBottomConstraint.constant = max(8, overlap + 8)
        let duration = info[UIResponder.keyboardAnimationDurationUserInfoKey] as? TimeInterval ?? 0
        UIView.animate(withDuration: duration) { self.view.layoutIfNeeded() }
    }

    // MARK: - Binding

    private func bindViewModel() {
        NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)
            .sink { [weak self] in self?.avoidKeyboard($0) }
            .store(in: &cancellables)

        viewModel.$items
            .sink { [weak self] in self?.show($0) }
            .store(in: &cancellables)
    }

    private func show(_ items: [PhotoCommentsViewModel.Item]) {
        self.items = items
        emptyLabel.isHidden = !items.isEmpty
        tableView.reloadData()
        guard !items.isEmpty else { return }
        tableView.scrollToRow(at: IndexPath(row: items.count - 1, section: 0), at: .bottom, animated: false)
    }
}

// MARK: - UITableViewDataSource

extension PhotoCommentsViewController: UITableViewDataSource {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        items.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: CommentCell.reuseID, for: indexPath)
        (cell as? CommentCell)?.configure(with: items[indexPath.row])
        return cell
    }
}

// MARK: - UITextFieldDelegate

extension PhotoCommentsViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        send()
        return true
    }
}
