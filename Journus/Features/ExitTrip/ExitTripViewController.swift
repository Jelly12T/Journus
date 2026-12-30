import UIKit

final class ExitTripViewController: UIViewController {

    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var messageLabel: UILabel!
    @IBOutlet private weak var buttonStackView: UIStackView!

    private let viewModel: ExitTripViewModel

    init(viewModel: ExitTripViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "ExitTripViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        titleLabel.setTitle(viewModel.title, size: 26, tracking: -0.03)
        messageLabel.font = AppFont.regular(16)
        messageLabel.text = viewModel.message
        setUpButtons()
    }

    // MARK: - Setup

    private func setUpButtons() {
        for action in viewModel.actions {
            let configuration = UIButton.Configuration.capsule(
                title: action.title,
                background: action.isDanger ? .dangerFill : .ink,
                foreground: action.isDanger ? .white : .onInk
            )
            addButton(configuration, height: 56) { [weak self] in self?.viewModel.perform(action) }
        }
        addButton(.text(viewModel.cancelTitle), height: 50) { [weak self] in self?.viewModel.cancel() }
    }

    private func addButton(_ configuration: UIButton.Configuration, height: CGFloat, onTap: @escaping () -> Void) {
        let button = UIButton(configuration: configuration, primaryAction: nil)
        button.addAction(UIAction { _ in onTap() }, for: .touchUpInside)
        button.heightAnchor.constraint(equalToConstant: height).isActive = true
        buttonStackView.addArrangedSubview(button)
    }
}
