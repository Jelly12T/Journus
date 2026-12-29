import Combine
import UIKit

final class LoginViewController: UIViewController {

    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var taglineLabel: UILabel!
    @IBOutlet private weak var buttonStackView: UIStackView!
    @IBOutlet private weak var appleButton: UIButton!
    @IBOutlet private weak var googleButton: UIButton!
    @IBOutlet private weak var termsLabel: UILabel!

    private let viewModel: LoginViewModel
    private var cancellables = Set<AnyCancellable>()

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

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    // MARK: - Actions

    @IBAction private func appleButtonTapped() {
        viewModel.signIn(with: .apple)
    }

    @IBAction private func googleButtonTapped() {
        viewModel.signIn(with: .google)
    }

    // MARK: - Setup

    private func setUpTexts() {
        let title = NSMutableAttributedString(string: "Journ", attributes: [.foregroundColor: UIColor.ink])
        title.append(NSAttributedString(string: "us", attributes: [.foregroundColor: UIColor.brand]))
        title.addAttributes(
            // kern = -2% cỡ chữ 44
            [.font: AppFont.heavy(44), .kern: -0.88],
            range: NSRange(location: 0, length: title.length)
        )
        titleLabel.attributedText = title
        taglineLabel.font = AppFont.regular(17)

        let terms = NSMutableAttributedString(string: "Tiếp tục là đồng ý với Điều khoản và Quyền riêng tư")
        for link in ["Điều khoản", "Quyền riêng tư"] {
            let range = (terms.string as NSString).range(of: link)
            terms.addAttribute(.underlineStyle, value: NSUnderlineStyle.single.rawValue, range: range)
        }
        termsLabel.font = AppFont.regular(13)
        termsLabel.attributedText = terms
        buttonStackView.setCustomSpacing(18, after: googleButton)
    }

    private func setUpButtons() {
        var apple = Self.buttonConfiguration(title: "Tiếp tục với Apple", background: .ink, foreground: .white)
        apple.image = UIImage(systemName: "applelogo")
        apple.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 18, weight: .medium)
        appleButton.configuration = apple

        var google = Self.buttonConfiguration(title: "Tiếp tục với Google", background: .white, foreground: .ink)
        google.image = .googleLogo
        google.background.strokeColor = .border
        google.background.strokeWidth = 1.5
        googleButton.configuration = google
    }

    private static func buttonConfiguration(
        title: String,
        background: UIColor,
        foreground: UIColor
    ) -> UIButton.Configuration {
        var configuration = UIButton.Configuration.filled()
        configuration.attributedTitle = AttributedString(
            title,
            attributes: AttributeContainer([.font: AppFont.semibold(17)])
        )
        configuration.baseBackgroundColor = background
        configuration.baseForegroundColor = foreground
        configuration.cornerStyle = .capsule
        configuration.imagePadding = 10
        return configuration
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
            .sink { [weak self] message in
                let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: "OK", style: .default))
                self?.present(alert, animated: true)
            }
            .store(in: &cancellables)
    }
}
