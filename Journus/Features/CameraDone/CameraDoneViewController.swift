import Combine
import UIKit

final class CameraDoneViewController: UIViewController {

    @IBOutlet private weak var backdropImageView: UIImageView!
    @IBOutlet private weak var backdropGradientView: GradientView!
    @IBOutlet private weak var closeButton: UIButton!
    @IBOutlet private weak var placeButton: UIButton!
    @IBOutlet private weak var cardView: UIView!
    @IBOutlet private weak var photoImageView: UIImageView!
    @IBOutlet private weak var playerView: LoopingPlayerView!
    @IBOutlet private weak var cardGradientView: GradientView!
    @IBOutlet private weak var stampLabel: UILabel!
    @IBOutlet private weak var noteField: UITextField!
    @IBOutlet private weak var audienceButton: UIButton!
    @IBOutlet private weak var sendButton: UIButton!
    @IBOutlet private weak var noticeLabel: UILabel!
    @IBOutlet private weak var sendBottomConstraint: NSLayoutConstraint!

    private let viewModel: CameraDoneViewModel
    // Vuốt lên quá 90 thì gửi
    private let swipeDistance: CGFloat = 90
    private let bottomSpacing: CGFloat = 30
    private var cancellables = Set<AnyCancellable>()

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    init(viewModel: CameraDoneViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "CameraDoneViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpViews()
        setUpGestures()
        bindViewModel()
        bindNotifications()
        viewModel.load()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        playerView.stop()
    }

    // MARK: - Actions

    @IBAction private func closeButtonTapped() {
        viewModel.discard()
    }

    @IBAction private func placeButtonTapped() {
        view.endEditing(true)
        viewModel.pickPlace()
    }

    @IBAction private func audienceButtonTapped() {
        viewModel.toggleAudience()
    }

    @IBAction private func sendButtonTapped() {
        send()
    }

    @IBAction private func noteChanged() {
        if noteField.markedTextRange == nil, let text = noteField.text, text.count > AppDefaults.captionMaxLength {
            noteField.text = String(text.prefix(AppDefaults.captionMaxLength))
        }
        viewModel.setCaption(noteField.text ?? "")
    }

    @objc private func cardPanned(_ gesture: UIPanGestureRecognizer) {
        let distance = min(0, gesture.translation(in: view).y)
        switch gesture.state {
        case .changed:
            cardView.transform = CGAffineTransform(translationX: 0, y: distance)
        case .ended where distance < -swipeDistance:
            send()
        case .ended, .cancelled, .failed:
            moveCard(to: .identity)
        default:
            break
        }
    }

    private func send() {
        let isSent = viewModel.send()
        moveCard(to: isSent ? CGAffineTransform(translationX: 0, y: -view.bounds.height) : .identity)
    }

    private func moveCard(to transform: CGAffineTransform) {
        UIView.animate(withDuration: 0.3) { self.cardView.transform = transform }
    }

    // MARK: - Setup

    private func setUpViews() {
        backdropImageView.alpha = 0.5
        backdropGradientView.configure(from: .ink.withAlphaComponent(0.3), to: .ink, end: 0.92)
        cardView.layer.cornerRadius = 40
        cardGradientView.configure(from: .black.withAlphaComponent(0), to: .black.withAlphaComponent(0.6))
        closeButton.configuration = .circle(symbol: "xmark", background: .white.withAlphaComponent(0.18), foreground: .white)
        closeButton.accessibilityLabel = "Bỏ tấm này"
        stampLabel.font = AppFont.mono(16)
        stampLabel.text = viewModel.stampText
        noticeLabel.font = AppFont.semibold(15)

        noteField.font = AppFont.semibold(18)
        noteField.backgroundColor = .ink.withAlphaComponent(0.72)
        noteField.layer.cornerRadius = 25
        noteField.clipsToBounds = true
        noteField.attributedPlaceholder = NSAttributedString(
            string: "viết gì đó",
            attributes: [.foregroundColor: UIColor.nightText]
        )
        noteField.accessibilityLabel = "Viết note"
        noteField.delegate = self
    }

    private func setUpGestures() {
        cardView.addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(cardPanned)))
        let tap = UITapGestureRecognizer(target: view, action: #selector(UIView.endEditing))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }

    // MARK: - Content

    private func show(_ content: CameraDoneViewModel.Content) {
        placeButton.isHidden = content.placeTitle == nil
        placeButton.configuration = pill(title: content.placeTitle ?? "", symbol: "chevron.down", placement: .trailing)
        placeButton.accessibilityLabel = "\(content.placeTitle ?? ""), chạm để đổi"

        let audience = content.sendsToGroup ? "Cả nhóm" : "Chỉ mình tôi"
        audienceButton.isHidden = !content.showsAudience
        audienceButton.configuration = pill(
            title: audience,
            symbol: content.sendsToGroup ? "person.2" : "lock",
            placement: .leading
        )
        audienceButton.accessibilityLabel = "Ai thấy ảnh này: \(audience)"

        sendButton.configuration = .circle(
            symbol: content.sendsToGroup ? "arrow.up" : "checkmark",
            pointSize: 34,
            background: .brand,
            foreground: .ink
        )
        sendButton.accessibilityLabel = content.sendsToGroup ? "Gửi" : "Lưu"
    }

    private func pill(title: String, symbol: String, placement: NSDirectionalRectEdge) -> UIButton.Configuration {
        var configuration = UIButton.Configuration.capsule(
            title: title,
            font: AppFont.semibold(16),
            background: .white.withAlphaComponent(0.18),
            symbol: symbol
        )
        configuration.imagePlacement = placement
        return configuration
    }

    private func show(_ image: UIImage) {
        photoImageView.image = image
        backdropImageView.image = image.blurredBackdrop()
        if let url = viewModel.videoURL {
            playerView.isHidden = false
            playerView.play(url)
        }
    }

    // MARK: - Binding

    private func bindViewModel() {
        viewModel.$content.compactMap { $0 }.sink { [weak self] in self?.show($0) }.store(in: &cancellables)
        viewModel.$image.compactMap { $0 }.sink { [weak self] in self?.show($0) }.store(in: &cancellables)
        viewModel.$notice.sink { [weak self] in self?.noticeLabel.text = $0 }.store(in: &cancellables)
    }

    private func bindNotifications() {
        let center = NotificationCenter.default
        center.publisher(for: UIApplication.didEnterBackgroundNotification)
            .sink { [weak self] _ in self?.viewModel.leaveApp() }
            .store(in: &cancellables)
        center.publisher(for: UIApplication.willEnterForegroundNotification)
            .sink { [weak self] _ in
                self?.playerView.resume()
                self?.viewModel.comeBack()
            }
            .store(in: &cancellables)
        center.publisher(for: UIResponder.keyboardWillChangeFrameNotification)
            .sink { [weak self] in self?.avoidKeyboard($0) }
            .store(in: &cancellables)
    }

    private func avoidKeyboard(_ notification: Notification) {
        guard let info = notification.userInfo,
              let screenFrame = info[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        let overlap = view.bounds.maxY - view.safeAreaInsets.bottom - view.convert(screenFrame, from: nil).minY
        sendBottomConstraint.constant = max(bottomSpacing, overlap + 12)
        let duration = info[UIResponder.keyboardAnimationDurationUserInfoKey] as? TimeInterval ?? 0
        UIView.animate(withDuration: duration) { self.view.layoutIfNeeded() }
    }
}

// MARK: - UITextFieldDelegate

extension CameraDoneViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        send()
        return true
    }
}
