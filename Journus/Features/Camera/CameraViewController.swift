import AVFoundation
import Combine
import UIKit

final class CameraViewController: UIViewController {

    @IBOutlet private weak var frameView: UIView!
    @IBOutlet private weak var previewView: CameraPreviewView!
    @IBOutlet private weak var accessView: UIView!
    @IBOutlet private weak var accessIconView: UIImageView!
    @IBOutlet private weak var accessTitleLabel: UILabel!
    @IBOutlet private weak var accessLabel: UILabel!
    @IBOutlet private weak var settingsButton: UIButton!
    @IBOutlet private weak var closeButton: UIButton!
    @IBOutlet private weak var placeButton: UIButton!
    @IBOutlet private weak var flashButton: UIButton!
    @IBOutlet private weak var noticeLabel: UILabel!
    @IBOutlet private weak var libraryButton: UIButton!
    @IBOutlet private weak var importButton: UIButton!
    @IBOutlet private weak var shutterButton: ShutterButton!
    @IBOutlet private weak var flipButton: UIButton!
    @IBOutlet private weak var hintLabel: UILabel!

    private let viewModel: CameraViewModel
    private var cancellables = Set<AnyCancellable>()

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    init(viewModel: CameraViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "CameraViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        addAmbientView().configure(with: viewModel.cover)
        setUpViews()
        bindViewModel()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        viewModel.start()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        viewModel.stop()
    }

    // MARK: - Actions

    @IBAction private func closeButtonTapped() {
        viewModel.close()
    }

    @IBAction private func flashButtonTapped() {
        viewModel.toggleFlash()
    }

    @IBAction private func flipButtonTapped() {
        viewModel.flip()
    }

    @IBAction private func shutterButtonTapped() {
        viewModel.capture()
    }

    @IBAction private func libraryButtonTapped() {
        viewModel.openImport()
    }

    @IBAction private func settingsButtonTapped() {
        viewModel.openSettings()
    }

    @objc private func shutterHeld(_ gesture: UILongPressGestureRecognizer) {
        switch gesture.state {
        case .began: viewModel.startRecording()
        case .ended, .cancelled, .failed: viewModel.stopRecording()
        default: break
        }
    }

    // MARK: - Setup

    private func setUpViews() {
        frameView.layer.cornerRadius = 44
        frameView.clipsToBounds = true
        previewView.attach(viewModel.camera.session)
        accessView.applyCardStyle(cornerRadius: 44)
        accessIconView.backgroundColor = .soft
        accessIconView.layer.cornerRadius = 42
        accessIconView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 30, weight: .medium)
        accessLabel.font = AppFont.regular(17)
        noticeLabel.font = AppFont.semibold(15)
        hintLabel.font = AppFont.regular(15)

        closeButton.configuration = .circle(symbol: "xmark", foreground: .white).onGlass(.onPhoto)
        closeButton.accessibilityLabel = "Thoát máy ảnh"
        flashButton.configuration = .circle(symbol: "bolt", foreground: .white).onGlass(.onPhoto)
        flipButton.configuration = .circle(symbol: "arrow.triangle.2.circlepath", background: .soft, foreground: .white)
        flipButton.accessibilityLabel = "Đổi camera trước, sau"
        libraryButton.configuration = .circle(symbol: "photo", background: .soft, foreground: .white)
        libraryButton.configuration?.cornerStyle = .fixed
        libraryButton.configuration?.background.cornerRadius = 18
        libraryButton.accessibilityLabel = "Lấy ảnh có sẵn trong máy"
        settingsButton.configuration = .capsule(title: "Mở Cài đặt")
        settingsButton.configuration?.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 30, bottom: 0, trailing: 30)
        importButton.configuration = .softCapsule(title: "Lấy ảnh từ máy", symbol: "photo")

        shutterButton.accessibilityLabel = "Chụp, giữ để quay video"
        let hold = UILongPressGestureRecognizer(target: self, action: #selector(shutterHeld))
        // Giữ quá 0,3 giây thì tính là quay
        hold.minimumPressDuration = 0.3
        hold.allowableMovement = .greatestFiniteMagnitude
        shutterButton.addGestureRecognizer(hold)
    }

    // MARK: - Content

    private func show(_ access: CameraViewModel.Access) {
        let isOff = access == .denied || access == .unavailable
        accessView.isHidden = !isOff
        previewView.isHidden = isOff
        frameView.backgroundColor = isOff ? .clear : .background
        importButton.isHidden = !isOff
        for control in [placeButton, flashButton, libraryButton, shutterButton, flipButton] as [UIView] {
            control.isHidden = isOff
        }
        settingsButton.isHidden = access != .denied
        shutterButton.isEnabled = access == .ready
        shutterButton.alpha = access == .ready ? 1 : 0.4
        accessTitleLabel.setTitle(access == .denied ? "Máy ảnh đang tắt" : "Không mở được máy ảnh", size: 27, tracking: -0.03)
        accessLabel.text = access == .denied
            ? "Bật Máy ảnh cho Journus trong Cài đặt."
            : "Bạn vẫn lấy được ảnh có sẵn trong máy."
    }

    private func show(_ flashMode: AVCaptureDevice.FlashMode) {
        let (symbol, label) = switch flashMode {
        case .on: ("bolt.fill", "Đèn flash: bật")
        case .off: ("bolt.slash", "Đèn flash: tắt")
        default: ("bolt.badge.automatic", "Đèn flash: tự động")
        }
        flashButton.configuration?.image = UIImage(systemName: symbol)
        flashButton.accessibilityLabel = label
    }

    private func show(placeTitle: String, recordingStart: Date?) {
        let isRecording = recordingStart != nil
        shutterButton.setRecording(isRecording)
        closeButton.isHidden = isRecording
        for button in [flashButton, flipButton, libraryButton] {
            button?.isHidden = isRecording || !accessView.isHidden
        }
        if let recordingStart {
            let seconds = max(0, Int(Date().timeIntervalSince(recordingStart)))
            let time = String(format: "%d:%02d", seconds / 60, seconds % 60)
            var configuration = UIButton.Configuration.capsule(title: time, font: AppFont.mono(20), foreground: .white).onGlass(.onPhoto)
            configuration.image = UIImage(systemName: "circle.fill")?.withTintColor(.brand, renderingMode: .alwaysOriginal)
            configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 10)
            placeButton.configuration = configuration
        } else {
            placeButton.configuration = .capsule(
                title: placeTitle,
                font: AppFont.semibold(16),
                foreground: .white,
                symbol: "mappin.and.ellipse"
            ).onGlass(.onPhoto)
        }
    }

    private func showLibrary(_ image: UIImage) {
        libraryButton.configuration?.image = nil
        libraryButton.configuration?.background.image = image
        libraryButton.configuration?.background.imageContentMode = .scaleAspectFill
        libraryButton.configuration?.background.strokeColor = .white.withAlphaComponent(0.85)
        libraryButton.configuration?.background.strokeWidth = 2
    }

    // MARK: - Binding

    private func bindViewModel() {
        viewModel.$access.sink { [weak self] in self?.show($0) }.store(in: &cancellables)
        viewModel.$flashMode.sink { [weak self] in self?.show($0) }.store(in: &cancellables)
        viewModel.$libraryImage.compactMap { $0 }.sink { [weak self] in self?.showLibrary($0) }.store(in: &cancellables)
        viewModel.$showsRecordHint.sink { [weak self] in self?.hintLabel.isHidden = !$0 }.store(in: &cancellables)
        viewModel.$notice
            .sink { [weak self] notice in
                self?.noticeLabel.text = notice
                if let notice {
                    UIAccessibility.post(notification: .announcement, argument: notice)
                }
            }
            .store(in: &cancellables)

        let clock = viewModel.$recordingStart
            .map { start -> AnyPublisher<Date?, Never> in
                guard start != nil else { return Just(nil).eraseToAnyPublisher() }
                return Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()
                    .map { _ in start }
                    .prepend(start)
                    .eraseToAnyPublisher()
            }
            .switchToLatest()
        viewModel.$placeTitle.combineLatest(clock)
            .sink { [weak self] in self?.show(placeTitle: $0, recordingStart: $1) }
            .store(in: &cancellables)
    }
}
