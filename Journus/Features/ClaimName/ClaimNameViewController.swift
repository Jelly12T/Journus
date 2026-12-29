import UIKit

final class ClaimNameViewController: UIViewController {

    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var subtitleLabel: UILabel!
    @IBOutlet private weak var buttonStackView: UIStackView!

    private let viewModel: ClaimNameViewModel

    init(viewModel: ClaimNameViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "ClaimNameViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpTexts()
        setUpButtons()
    }

    // MARK: - Setup

    private func setUpTexts() {
        titleLabel.setTitle(viewModel.title, size: 26, tracking: -0.03)
        subtitleLabel.font = AppFont.regular(16)
        subtitleLabel.text = viewModel.subtitle
    }

    private func setUpButtons() {
        for name in viewModel.names {
            addButton(configuration: .capsule(title: viewModel.buttonTitle(for: name)), height: 56) { [weak self] in
                self?.viewModel.pick(name)
            }
        }
        addButton(configuration: .text("Không, mình là người khác"), height: 50) { [weak self] in
            self?.viewModel.pick(nil)
        }
    }

    private func addButton(configuration: UIButton.Configuration, height: CGFloat, onTap: @escaping () -> Void) {
        let button = UIButton(configuration: configuration, primaryAction: UIAction { _ in onTap() })
        button.configuration = configuration
        button.heightAnchor.constraint(equalToConstant: height).isActive = true
        buttonStackView.addArrangedSubview(button)
    }
}
