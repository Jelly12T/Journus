import Combine
import UIKit

final class TripMoneyViewController: UIViewController {

    @IBOutlet private weak var emptyView: UIView!
    @IBOutlet private weak var captionLabel: UILabel!
    @IBOutlet private weak var totalLabel: UILabel!
    @IBOutlet private weak var hintLabel: UILabel!
    @IBOutlet private weak var listView: UIView!
    @IBOutlet private weak var scrollView: UIScrollView!
    @IBOutlet private weak var debtCardView: DebtCardView!
    @IBOutlet private weak var othersStackView: UIStackView!
    @IBOutlet private weak var spendingTitleLabel: UILabel!
    @IBOutlet private weak var spendingTotalLabel: UILabel!
    @IBOutlet private weak var rowsStackView: UIStackView!
    @IBOutlet private weak var fadeView: GradientView!

    private let viewModel: TripMoneyViewModel
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: TripMoneyViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "TripMoneyViewController", bundle: nil)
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

    // Chỉ được gọi khi chuyển sang tab này, không gọi khi quay lại từ màn khoản chi
    override func didMove(toParent parent: UIViewController?) {
        super.didMove(toParent: parent)
        guard parent != nil else { return }
        viewModel.enter()
    }

    // MARK: - Setup

    private func setUpViews() {
        captionLabel.font = AppFont.regular(17)
        totalLabel.setTitle("0 đ", font: AppFont.mono(76), tracking: -0.07)
        hintLabel.font = AppFont.regular(17)
        spendingTitleLabel.setTitle("Cả nhóm đã chi", size: 20, tracking: -0.025)
        // Chừa chỗ cho nút máy ảnh
        scrollView.contentInset.bottom = 130
        othersStackView.isLayoutMarginsRelativeArrangement = true
        othersStackView.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 8)
        fadeView.configure(from: .background.withAlphaComponent(0), to: .background, end: 0.7)
        debtCardView.onMark = { [weak self] in self?.viewModel.mark($0) }
        debtCardView.onToggle = { [weak self] in self?.viewModel.toggleOwn() }
    }

    // MARK: - Content

    private func show(_ content: MoneyContent) {
        emptyView.isHidden = !content.isEmpty
        listView.isHidden = content.isEmpty
        debtCardView.configure(with: content)
        showOthers(content)
        spendingTotalLabel.setTitle(content.total, font: AppFont.mono(17), tracking: -0.03)
        rowsStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        content.rows.map(makeRow).forEach(rowsStackView.addArrangedSubview)
    }

    private func showOthers(_ content: MoneyContent) {
        othersStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        othersStackView.isHidden = content.others.isEmpty
        guard !content.others.isEmpty else { return }

        let isOpen = content.areOthersOpen
        let title = "\(content.others.count) khoản nợ khác trong nhóm"
        let label = UILabel()
        label.text = title
        label.font = AppFont.regular(16)
        label.textColor = .textSecondary
        let arrowView = UIImageView(image: UIImage(systemName: isOpen ? "chevron.up" : "chevron.down"))
        arrowView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold)
        arrowView.tintColor = .textSecondary
        arrowView.setContentHuggingPriority(.required, for: .horizontal)
        let row = UIStackView(arrangedSubviews: [label, arrowView])
        row.alignment = .center

        let button = TapView(content: row)
        button.accessibilityLabel = title
        button.accessibilityValue = isOpen ? "đang mở" : "đang đóng"
        button.addAction(UIAction { [weak self] _ in self?.viewModel.toggleOthers() }, for: .touchUpInside)
        button.heightAnchor.constraint(equalToConstant: 56).isActive = true
        othersStackView.addArrangedSubview(button)
        guard isOpen else { return }
        for line in content.others {
            othersStackView.addArrangedSubview(DebtRowView(line: line) { [weak self] in self?.viewModel.mark(line) })
        }
    }

    private func makeRow(_ row: MoneyContent.Row) -> UIView {
        var isSettlement = false
        if case .settlement = row.kind { isSettlement = true }
        return MoneyRowView(
            row: row,
            onTap: { [viewModel] in isSettlement ? viewModel.toggleSettlement(row.id) : viewModel.openExpense(row.id) },
            onUndo: { [viewModel] in isSettlement ? viewModel.undoSettlement(row.id) : viewModel.restoreExpense(row.id) }
        )
    }

    // MARK: - Binding

    private func bindViewModel() {
        viewModel.$content.compactMap { $0 }.sink { [weak self] in self?.show($0) }.store(in: &cancellables)
    }
}
