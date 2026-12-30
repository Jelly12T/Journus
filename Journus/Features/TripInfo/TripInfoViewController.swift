import Combine
import UIKit

final class TripInfoViewController: UIViewController {

    @IBOutlet private weak var backButton: UIButton!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var scrollView: UIScrollView!
    @IBOutlet private weak var infoCardView: UIView!
    @IBOutlet private weak var nameField: UITextField!
    @IBOutlet private weak var dateControl: UIControl!
    @IBOutlet private weak var dateTitleLabel: UILabel!
    @IBOutlet private weak var dateLabel: UILabel!
    @IBOutlet private weak var dateArrowView: UIImageView!
    @IBOutlet private weak var membersCardView: UIView!
    @IBOutlet private weak var memberStackView: UIStackView!
    @IBOutlet private weak var inviteButton: UIButton!
    @IBOutlet private weak var switchesCardView: UIView!
    @IBOutlet private weak var shareTitleLabel: UILabel!
    @IBOutlet private weak var shareHintLabel: UILabel!
    @IBOutlet private weak var shareSwitch: UISwitch!
    @IBOutlet private weak var viewLinkView: UIView!
    @IBOutlet private weak var viewLinkTitleLabel: UILabel!
    @IBOutlet private weak var viewLinkHintLabel: UILabel!
    @IBOutlet private weak var viewLinkSwitch: UISwitch!
    @IBOutlet private weak var viewLinkButtonView: UIView!
    @IBOutlet private weak var viewLinkButton: UIButton!
    @IBOutlet private weak var exitButton: UIButton!

    private let viewModel: TripInfoViewModel
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: TripInfoViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "TripInfoViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        addAmbientView().configure(with: viewModel.cover)
        setUpTexts()
        setUpControls()
        viewModel.$trip
            .compactMap { $0 }
            .sink { [weak self] in self?.show($0) }
            .store(in: &cancellables)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // iOS 26 bỏ qua màu núm đặt trước khi màn hiện
        [shareSwitch, viewLinkSwitch].forEach(updateThumb)
    }

    // MARK: - Actions

    @IBAction private func backButtonTapped() {
        view.endEditing(true)
        viewModel.close()
    }

    @IBAction private func dateControlTapped() {
        view.endEditing(true)
        viewModel.pickDates()
    }

    @IBAction private func inviteButtonTapped() {
        view.endEditing(true)
        viewModel.inviteFriends()
    }

    @IBAction private func shareSwitchChanged() {
        updateThumb(of: shareSwitch)
        viewModel.setSharesPhotos(shareSwitch.isOn)
    }

    @IBAction private func viewLinkSwitchChanged() {
        updateThumb(of: viewLinkSwitch)
        viewModel.setViewLink(viewLinkSwitch.isOn)
    }

    @IBAction private func viewLinkButtonTapped() {
        viewModel.shareViewLink()
    }

    @IBAction private func exitButtonTapped() {
        view.endEditing(true)
        viewModel.exitTrip()
    }

    // MARK: - Setup

    private func setUpTexts() {
        titleLabel.font = AppFont.semibold(17)
        nameField.font = AppFont.bold(27)
        nameField.delegate = self
        dateTitleLabel.font = AppFont.regular(17)
        dateLabel.font = AppFont.semibold(17)
        for label in [shareTitleLabel, viewLinkTitleLabel] {
            label?.font = AppFont.semibold(17)
        }
        for label in [shareHintLabel, viewLinkHintLabel] {
            label?.font = AppFont.regular(15)
        }
    }

    private func setUpControls() {
        backButton.configuration = .circle(symbol: "chevron.left")
        backButton.accessibilityLabel = "Quay lại"
        inviteButton.configuration = .capsule(title: "Mời thêm bạn", symbol: "plus")
        viewLinkButton.configuration = .softCapsule(title: "Gửi link xem", font: AppFont.semibold(16), symbol: "link")
        for card in [infoCardView, membersCardView, switchesCardView] {
            card?.applyCardStyle(cornerRadius: 34)
            card?.clipsToBounds = true
        }
        shareSwitch.onTintColor = .ink
        shareSwitch.accessibilityLabel = shareTitleLabel.text
        viewLinkSwitch.onTintColor = .ink
        viewLinkSwitch.accessibilityLabel = viewLinkTitleLabel.text
        dateControl.isAccessibilityElement = true
        scrollView.keyboardDismissMode = .onDrag
    }

    // Công tắc bật có nền sáng nên núm phải tối
    private func updateThumb(of control: UISwitch) {
        control.thumbTintColor = control.isOn ? .onInk : .ink
    }

    // MARK: - Content

    private func show(_ trip: Trip) {
        let isOwner = viewModel.isOwner(of: trip)
        if !nameField.isFirstResponder {
            nameField.text = trip.name
        }
        nameField.isUserInteractionEnabled = isOwner
        nameField.accessibilityLabel = "Tên chuyến"

        let dates = trip.dates?.text ?? "Chưa chốt"
        dateLabel.text = dates
        dateControl.accessibilityLabel = "Ngày đi, \(dates)"
        dateControl.accessibilityTraits = isOwner ? .button : .staticText
        dateControl.isEnabled = isOwner
        dateArrowView.isHidden = !isOwner

        memberStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        viewModel.memberItems(for: trip).map(MemberRowView.init).forEach(memberStackView.addArrangedSubview)

        shareSwitch.setOn(viewModel.sharesPhotos(in: trip), animated: false)
        viewLinkView.isHidden = !isOwner
        viewLinkSwitch.setOn(trip.isViewLinkOn, animated: false)
        viewLinkButtonView.isHidden = !isOwner || !trip.isViewLinkOn
        [shareSwitch, viewLinkSwitch].forEach(updateThumb)
        exitButton.configuration = .text(viewModel.exitTitle(for: trip), foreground: .danger)
    }
}

// MARK: - UITextFieldDelegate

extension TripInfoViewController: UITextFieldDelegate {

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
    }

    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        guard textField.markedTextRange == nil, let text = textField.text, let range = Range(range, in: text) else { return true }
        return string.isEmpty || text.replacingCharacters(in: range, with: string).count <= AppDefaults.tripNameMaxLength
    }

    func textFieldDidEndEditing(_ textField: UITextField) {
        viewModel.rename(to: textField.text ?? "")
    }
}
