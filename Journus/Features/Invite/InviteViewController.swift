import Combine
import UIKit

final class InviteViewController: UIViewController {

    @IBOutlet private weak var loadingView: UIActivityIndicatorView!
    @IBOutlet private weak var contentView: UIView!
    @IBOutlet private weak var coverView: UIView!
    @IBOutlet private weak var coverImageView: UIImageView!
    @IBOutlet private weak var gradientView: GradientView!
    @IBOutlet private weak var inviterLabel: UILabel!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var dateLabel: UILabel!
    @IBOutlet private weak var closeButton: UIButton!
    @IBOutlet private weak var avatarStackView: AvatarStackView!
    @IBOutlet private weak var memberCountLabel: UILabel!
    @IBOutlet private weak var joinButton: UIButton!

    private let viewModel: InviteViewModel
    private lazy var ambientView = addAmbientView()
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: InviteViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "InviteViewController", bundle: nil)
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
        viewModel.load()
    }

    // MARK: - Actions

    @IBAction private func closeButtonTapped() {
        viewModel.close()
    }

    @IBAction private func joinButtonTapped() {
        viewModel.join()
    }

    // MARK: - Setup

    private func setUpViews() {
        closeButton.configuration = .circle(symbol: "xmark", foreground: .white).onGlass(.onPhoto)
        closeButton.accessibilityLabel = "Đóng lời mời"
        joinButton.configuration = .capsule(title: "Tham gia")
        coverView.layer.cornerRadius = 44
        gradientView.configure([
            (.black.withAlphaComponent(0), 0),
            (.black.withAlphaComponent(0.6), 0.46),
            (.black.withAlphaComponent(0.74), 1)
        ])
        inviterLabel.font = AppFont.semibold(18)
        dateLabel.font = AppFont.mono(16)
        memberCountLabel.font = AppFont.regular(16)
        contentView.isHidden = true
    }

    private func show(_ preview: InvitePreview) {
        coverImageView.image = preview.cover
        ambientView.configure(with: preview.cover)
        inviterLabel.text = "\(preview.inviterName) rủ bạn đi cùng"
        titleLabel.setTitle(preview.tripName, size: 46, tracking: -0.045)
        dateLabel.text = preview.dates?.stampText ?? "Chưa chốt ngày"
        memberCountLabel.text = "\(preview.memberInitials.count) người đang ở trong nhóm"
        avatarStackView.configure(initials: preview.memberInitials)
        contentView.isHidden = false
        loadingView.stopAnimating()
    }

    // MARK: - Binding

    private func bindViewModel() {
        viewModel.$preview
            .compactMap { $0 }
            .sink { [weak self] in self?.show($0) }
            .store(in: &cancellables)

        viewModel.$isJoining
            .sink { [weak self] isJoining in
                self?.joinButton.configuration?.showsActivityIndicator = isJoining
                self?.joinButton.isUserInteractionEnabled = !isJoining
            }
            .store(in: &cancellables)
    }
}
