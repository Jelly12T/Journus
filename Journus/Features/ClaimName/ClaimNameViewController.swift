import UIKit

final class ClaimNameViewController: UIViewController {

    @IBOutlet private weak var avatarView: AvatarView!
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
        titleLabel.font = AppFont.heavy(22)
        titleLabel.text = viewModel.title
        subtitleLabel.font = AppFont.regular(15)
        subtitleLabel.text = viewModel.subtitle

        avatarView.isHidden = viewModel.singleName == nil
        if let name = viewModel.singleName {
            avatarView.configure(
                initial: String(name.name.prefix(1)),
                colorIndex: viewModel.firstColorIndex,
                borderColor: .white
            )
        }
    }

    private func setUpButtons() {
        for name in viewModel.names {
            addButton(
                configuration: .capsule(title: viewModel.buttonTitle(for: name), background: .brand, foreground: .white),
                height: 54
            ) { [weak self] in self?.viewModel.pick(name) }
        }

        var other = UIButton.Configuration.plain()
        other.attributedTitle = AttributedString(
            "Không, mình là người khác",
            attributes: AttributeContainer([.font: AppFont.semibold(16)])
        )
        other.baseForegroundColor = .brand
        addButton(configuration: other, height: 48) { [weak self] in self?.viewModel.pick(nil) }
    }

    private func addButton(configuration: UIButton.Configuration, height: CGFloat, onTap: @escaping () -> Void) {
        let button = UIButton(configuration: configuration, primaryAction: UIAction { _ in onTap() })
        button.configuration = configuration
        button.heightAnchor.constraint(equalToConstant: height).isActive = true
        buttonStackView.addArrangedSubview(button)
    }
}
