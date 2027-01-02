import UIKit

final class TripPickViewController: UIViewController {

    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var tableView: UITableView!
    @IBOutlet private weak var tableHeightConstraint: NSLayoutConstraint!

    private let rowHeight: CGFloat = 68
    private let maxVisibleRows: CGFloat = 6.5
    private let viewModel: TripPickViewModel

    init(viewModel: TripPickViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "TripPickViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        titleLabel.setTitle("Đưa vào chuyến nào?", size: 26, tracking: -0.03)
        setUpTable()
    }

    // MARK: - Setup

    private func setUpTable() {
        let rowCount = CGFloat(viewModel.items.count + 1)
        tableView.register(TripPickCell.self, forCellReuseIdentifier: TripPickCell.reuseID)
        tableView.dataSource = self
        tableView.delegate = self
        tableView.rowHeight = rowHeight
        tableView.separatorStyle = .none
        tableView.backgroundColor = .clear
        tableView.isScrollEnabled = rowCount > maxVisibleRows
        tableHeightConstraint.constant = min(rowCount, maxVisibleRows) * rowHeight
    }
}

// MARK: - UITableViewDataSource

extension TripPickViewController: UITableViewDataSource {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        viewModel.items.count + 1
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: TripPickCell.reuseID, for: indexPath)
        let item = viewModel.items.indices.contains(indexPath.row) ? viewModel.items[indexPath.row] : nil
        (cell as? TripPickCell)?.configure(with: item)
        return cell
    }
}

// MARK: - UITableViewDelegate

extension TripPickViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if viewModel.items.indices.contains(indexPath.row) {
            viewModel.pick(at: indexPath.row)
        } else {
            viewModel.create()
        }
    }
}
