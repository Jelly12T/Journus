import Combine
import UIKit

final class AccountDeleteViewController: UIViewController {

    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var messageLabel: UILabel!
    @IBOutlet private weak var handoverStackView: UIStackView!
    @IBOutlet private weak var deleteButton: UIButton!
    @IBOutlet private weak var cancelButton: UIButton!

    private let viewModel: AccountDeleteViewModel
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: AccountDeleteViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "AccountDeleteViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpViews()
        viewModel.$heirIDs
            .sink { [weak self] heirIDs in
                self?.handoverStackView.arrangedSubviews.forEach { ($0 as? HeirPickView)?.showSelected(heirIDs) }
            }
            .store(in: &cancellables)
    }

    // MARK: - Actions

    @IBAction private func deleteButtonTapped() {
        viewModel.delete()
    }

    @IBAction private func cancelButtonTapped() {
        viewModel.cancel()
    }

    // MARK: - Setup

    private func setUpViews() {
        titleLabel.setTitle("Xoá tài khoản?", size: 26, tracking: -0.03)
        messageLabel.font = AppFont.regular(16)
        deleteButton.configuration = .capsule(title: "Xoá tài khoản", background: .dangerFill, foreground: .white)
        cancelButton.configuration = .text("Giữ lại")
        for handover in viewModel.handovers {
            handoverStackView.addArrangedSubview(HeirPickView(handover: handover) { [weak self] in
                self?.viewModel.pick($0, for: handover)
            })
        }
    }
}
