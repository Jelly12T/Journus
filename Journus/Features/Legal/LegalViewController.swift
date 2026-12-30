import UIKit

final class LegalViewController: UIViewController {

    @IBOutlet private weak var backButton: UIButton!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var textView: UITextView!

    private let viewModel: LegalViewModel

    init(viewModel: LegalViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "LegalViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        _ = addAmbientView()
        backButton.configuration = .circle(symbol: "chevron.left")
        backButton.accessibilityLabel = "Quay lại"
        titleLabel.font = AppFont.semibold(17)
        titleLabel.text = viewModel.title
        textView.textContainerInset = UIEdgeInsets(top: 12, left: 24, bottom: 60, right: 24)
        textView.textContainer.lineFragmentPadding = 0
        textView.attributedText = LegalText.attributed(from: viewModel.content)
    }

    // MARK: - Actions

    @IBAction private func backButtonTapped() {
        viewModel.close()
    }
}
