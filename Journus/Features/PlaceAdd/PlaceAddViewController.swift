import Combine
import UIKit

final class PlaceAddViewController: UIViewController {

    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var closeButton: UIButton!
    @IBOutlet private weak var doneButton: UIButton!
    @IBOutlet private weak var searchField: UITextField!
    @IBOutlet private weak var dayStripView: DayStripView!
    @IBOutlet private weak var headingLabel: UILabel!
    @IBOutlet private weak var headingTopConstraint: NSLayoutConstraint!
    @IBOutlet private weak var tableView: UITableView!
    @IBOutlet private weak var statusLabel: UILabel!
    @IBOutlet private weak var statusBottomConstraint: NSLayoutConstraint!

    private let viewModel: PlaceAddViewModel
    private var items: [PlaceAddViewModel.Item] = []
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: PlaceAddViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "PlaceAddViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpViews()
        setUpTable()
        bindViewModel()
        searchField.becomeFirstResponder()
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
        view.endEditing(true)
        viewModel.close()
    }

    @IBAction private func searchChanged() {
        viewModel.search(searchField.text ?? "")
    }

    // MARK: - Setup

    private func setUpViews() {
        titleLabel.font = AppFont.semibold(17)
        closeButton.configuration = .circle(symbol: "xmark")
        closeButton.accessibilityLabel = "Đóng"
        doneButton.configuration = .capsule(title: "Xong", font: AppFont.semibold(16))
        headingLabel.font = AppFont.medium(15)
        statusLabel.font = AppFont.semibold(16)

        searchField.font = AppFont.medium(18)
        searchField.backgroundColor = .white
        searchField.layer.cornerRadius = 30
        let icon = UIImageView(image: UIImage(systemName: "magnifyingglass"))
        icon.tintColor = .ink
        icon.contentMode = .center
        icon.frame = CGRect(x: 0, y: 0, width: 52, height: 60)
        searchField.leftView = icon
        searchField.leftViewMode = .always
        searchField.accessibilityLabel = "Tìm nơi"
        searchField.delegate = self

        dayStripView.isHidden = viewModel.days.isEmpty
        headingTopConstraint.constant = viewModel.days.isEmpty ? 18 : 94
        dayStripView.onPick = { [weak self] in self?.viewModel.pick($0) }
    }

    private func setUpTable() {
        tableView.register(FoundPlaceCell.self, forCellReuseIdentifier: FoundPlaceCell.reuseID)
        tableView.dataSource = self
        tableView.delegate = self
        tableView.rowHeight = 74
        tableView.separatorColor = .line
        tableView.separatorInset = .zero
        tableView.keyboardDismissMode = .onDrag

        var configuration = UIButton.Configuration.text("Ghim trên bản đồ")
        configuration.image = UIImage(systemName: "mappin.and.ellipse")
        configuration.imagePadding = 9
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 4, bottom: 0, trailing: 4)
        let pinButton = UIButton(configuration: configuration)
        pinButton.contentHorizontalAlignment = .leading
        pinButton.frame = CGRect(x: 0, y: 0, width: 0, height: 64)
        pinButton.addAction(UIAction { [weak self] _ in
            self?.view.endEditing(true)
            self?.viewModel.pinOnMap()
        }, for: .touchUpInside)
        tableView.tableFooterView = pinButton
    }

    // MARK: - Keyboard

    private func avoidKeyboard(_ notification: Notification) {
        guard let info = notification.userInfo,
              let screenFrame = info[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        let overlap = view.bounds.maxY - view.safeAreaInsets.bottom - view.convert(screenFrame, from: nil).minY
        statusBottomConstraint.constant = max(10, overlap + 10)
        let duration = info[UIResponder.keyboardAnimationDurationUserInfoKey] as? TimeInterval ?? 0
        UIView.animate(withDuration: duration) { self.view.layoutIfNeeded() }
    }

    // MARK: - Binding

    private func bindViewModel() {
        NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)
            .sink { [weak self] in self?.avoidKeyboard($0) }
            .store(in: &cancellables)

        viewModel.$items
            .sink { [weak self] in
                self?.items = $0
                self?.tableView.reloadData()
            }
            .store(in: &cancellables)

        viewModel.$heading.sink { [weak self] in self?.headingLabel.text = $0 }.store(in: &cancellables)
        viewModel.$status.sink { [weak self] in self?.statusLabel.text = $0 }.store(in: &cancellables)
        viewModel.$hasAdded
            .sink { [weak self] in
                self?.closeButton.isHidden = $0
                self?.doneButton.isHidden = !$0
            }
            .store(in: &cancellables)

        viewModel.$day
            .sink { [weak self] day in
                guard let self else { return }
                dayStripView.configure(days: viewModel.days, selected: day)
            }
            .store(in: &cancellables)
    }
}

// MARK: - UITableView

extension PlaceAddViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        items.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: FoundPlaceCell.reuseID, for: indexPath)
        (cell as? FoundPlaceCell)?.configure(with: items[indexPath.row])
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        viewModel.toggle(at: indexPath.row)
    }
}

// MARK: - UITextFieldDelegate

extension PlaceAddViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
    }
}
