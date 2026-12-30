import UIKit

final class PlacePickViewController: UIViewController {

    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var tableView: UITableView!
    @IBOutlet private weak var tableHeightConstraint: NSLayoutConstraint!

    private let rowHeight: CGFloat = 62
    private let maxVisibleRows = 6
    private let cellID = "PlaceCell"
    private let viewModel: PlacePickViewModel

    init(viewModel: PlacePickViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "PlacePickViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        titleLabel.setTitle("Ở nơi nào?", size: 26, tracking: -0.03)
        setUpTable()
    }

    // MARK: - Setup

    private func setUpTable() {
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: cellID)
        tableView.dataSource = self
        tableView.delegate = self
        tableView.rowHeight = rowHeight
        tableView.separatorColor = .line
        tableView.separatorInset = .zero
        tableView.backgroundColor = .clear
        tableView.isScrollEnabled = viewModel.items.count > maxVisibleRows
        tableHeightConstraint.constant = CGFloat(min(viewModel.items.count, maxVisibleRows)) * rowHeight
    }
}

// MARK: - UITableViewDataSource

extension PlacePickViewController: UITableViewDataSource {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        viewModel.items.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: cellID, for: indexPath)
        let item = viewModel.items[indexPath.row]
        var content = UIListContentConfiguration.subtitleCell()
        content.text = item.name
        content.textProperties.font = AppFont.semibold(17)
        content.textProperties.color = .ink
        content.secondaryText = item.detail
        content.secondaryTextProperties.font = AppFont.regular(15)
        content.secondaryTextProperties.color = .textSecondary
        content.directionalLayoutMargins = .zero
        content.textToSecondaryTextVerticalPadding = 2
        cell.contentView.directionalLayoutMargins = .zero
        cell.contentConfiguration = content
        cell.backgroundColor = .clear
        cell.tintColor = .ink
        cell.accessoryType = item.isSelected ? .checkmark : .none
        return cell
    }
}

// MARK: - UITableViewDelegate

extension PlacePickViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        viewModel.pick(at: indexPath.row)
    }
}
