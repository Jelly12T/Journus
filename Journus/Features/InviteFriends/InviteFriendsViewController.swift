import UIKit

final class InviteFriendsViewController: UIViewController {

    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var codeBackgroundView: UIView!
    @IBOutlet private weak var codeImageView: UIImageView!
    @IBOutlet private weak var shareButton: UIButton!
    @IBOutlet private weak var closeButton: UIButton!

    private let viewModel: InviteFriendsViewModel

    init(viewModel: InviteFriendsViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "InviteFriendsViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        titleLabel.setTitle("Rủ bạn vào chuyến", size: 26, tracking: -0.03)
        shareButton.configuration = .capsule(title: "Gửi link mời", symbol: "link")
        closeButton.configuration = .text(viewModel.closeTitle)
        viewModel.renewInviteIfNeeded()
        codeBackgroundView.layer.cornerRadius = 32
        codeImageView.layer.magnificationFilter = .nearest
        codeImageView.image = viewModel.inviteText.flatMap(QRCode.image)
        codeImageView.isAccessibilityElement = true
        codeImageView.accessibilityLabel = "Mã QR mời vào chuyến"
    }

    // MARK: - Actions

    @IBAction private func shareButtonTapped() {
        viewModel.share()
    }

    @IBAction private func closeButtonTapped() {
        viewModel.close()
    }
}
