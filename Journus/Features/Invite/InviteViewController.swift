import Combine
import UIKit

final class InviteViewController: UIViewController {

    @IBOutlet private weak var closeButton: UIButton!
    @IBOutlet private weak var loadingView: UIActivityIndicatorView!
    @IBOutlet private weak var contentView: UIView!
    @IBOutlet private weak var inviterAvatarView: AvatarView!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var coverView: InviteCoverView!
    @IBOutlet private weak var dateStripView: UIView!
    @IBOutlet private weak var statusLabel: UILabel!
    @IBOutlet private weak var dateLabel: UILabel!
    @IBOutlet private weak var avatarStackView: UIStackView!
    @IBOutlet private weak var memberCountLabel: UILabel!
    @IBOutlet private weak var joinButton: UIButton!

    private let maxAvatars = 5
    private let viewModel: InviteViewModel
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
        closeButton.configuration = .circle(symbol: "xmark", pointSize: 16, background: .sky, foreground: .ink)
        closeButton.accessibilityLabel = "Đóng lời mời"
        joinButton.configuration = .capsule(title: "Tham gia", background: .brand, foreground: .white)

        titleLabel.font = AppFont.heavy(24)
        statusLabel.font = AppFont.semibold(16)
        memberCountLabel.font = AppFont.regular(15)
        dateLabel.font = AppFont.film(27)
        dateLabel.layer.shadowColor = UIColor.filmGlow.cgColor
        dateLabel.layer.shadowOpacity = 0.7
        dateLabel.layer.shadowOffset = .zero
        dateLabel.layer.shadowRadius = 3
        dateStripView.layer.cornerRadius = 10
        contentView.isHidden = true
    }

    private func show(_ preview: InvitePreview) {
        titleLabel.text = "\(preview.inviterName) rủ bạn đi cùng"
        inviterAvatarView.configure(
            initial: String(preview.inviterName.prefix(1)),
            colorIndex: preview.inviterIndex,
            borderColor: .white
        )
        coverView.configure(image: preview.cover, tripName: preview.tripName)
        statusLabel.text = viewModel.statusText(for: preview)
        dateLabel.text = viewModel.dateText(for: preview)
        memberCountLabel.text = "\(preview.memberInitials.count) người đang ở trong nhóm"

        avatarStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (index, initial) in preview.memberInitials.prefix(maxAvatars).enumerated() {
            let avatar = AvatarView()
            avatar.configure(initial: initial, colorIndex: index, borderColor: .background)
            avatar.widthAnchor.constraint(equalToConstant: 34).isActive = true
            avatar.heightAnchor.constraint(equalToConstant: 34).isActive = true
            avatarStackView.addArrangedSubview(avatar)
        }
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
