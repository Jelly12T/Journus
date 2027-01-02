import Combine
import UIKit

final class LoginViewController: UIViewController {

    @IBOutlet private weak var gradientView: GradientView!
    @IBOutlet private weak var logoImageView: UIImageView!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var taglineLabel: UILabel!
    @IBOutlet private weak var buttonStackView: UIStackView!
    @IBOutlet private weak var appleButton: UIButton!
    @IBOutlet private weak var googleButton: UIButton!
    @IBOutlet private weak var termsLabel: UILabel!
    @IBOutlet private weak var termsButton: UIButton!
    @IBOutlet private weak var andLabel: UILabel!
    @IBOutlet private weak var privacyButton: UIButton!

    private let viewModel: LoginViewModel
    private var cancellables = Set<AnyCancellable>()

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    init(viewModel: LoginViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "LoginViewController", bundle: nil)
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
        bindViewModel()
    }

    // MARK: - Actions

    @IBAction private func appleButtonTapped() {
        viewModel.signIn(with: .apple)
    }

    @IBAction private func googleButtonTapped() {
        viewModel.signIn(with: .google)
    }

    @IBAction private func termsButtonTapped() {
        viewModel.openLegal(.terms)
    }

    @IBAction private func privacyButtonTapped() {
        viewModel.openLegal(.privacy)
    }

    // MARK: - Setup

    private func setUpTexts() {
        gradientView.configure([
            (.background.withAlphaComponent(0), 0),
            (.background.withAlphaComponent(0.62), 0.38),
            (.background.withAlphaComponent(0.92), 0.72)
        ])
        logoImageView.layer.cornerRadius = 22
        logoImageView.layer.borderWidth = 1
        logoImageView.layer.borderColor = UIColor.glassFloatLine.cgColor
        titleLabel.setTitle("Journus", size: 60, tracking: -0.055)
        taglineLabel.font = AppFont.medium(20)

        termsLabel.font = AppFont.regular(15)
        andLabel.font = AppFont.regular(15)
        termsButton.configuration = link(LegalData.Document.terms.title)
        privacyButton.configuration = link(LegalData.Document.privacy.title)
    }

    private func link(_ title: String) -> UIButton.Configuration {
        var configuration = UIButton.Configuration.plain()
        configuration.attributedTitle = AttributedString(title, attributes: AttributeContainer([
            .font: AppFont.regular(15),
            .underlineStyle: NSUnderlineStyle.single.rawValue
        ]))
        configuration.baseForegroundColor = .white
        configuration.titleLineBreakMode = .byTruncatingTail
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 4)
        return configuration
    }

    private func setUpButtons() {
        appleButton.configuration = .capsule(title: "Tiếp tục với Apple", background: .white, symbol: "applelogo")
        var google = UIButton.Configuration.capsule(title: "Tiếp tục với Google", foreground: .white).onGlass(.light)
        google.background.strokeWidth = 0
        google.image = .googleLogo
        googleButton.configuration = google
    }

    // MARK: - Binding

    private func bindViewModel() {
        viewModel.$loadingProvider
            .sink { [weak self] provider in
                guard let self else { return }
                appleButton.configuration?.showsActivityIndicator = provider == .apple
                googleButton.configuration?.showsActivityIndicator = provider == .google
                buttonStackView.isUserInteractionEnabled = provider == nil
            }
            .store(in: &cancellables)

        viewModel.$errorMessage
            .compactMap { $0 }
            .sink { [weak self] in self?.showMessage($0) }
            .store(in: &cancellables)
    }
}
