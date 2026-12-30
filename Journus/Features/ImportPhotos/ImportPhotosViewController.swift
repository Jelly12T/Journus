import Combine
import UIKit

final class ImportPhotosViewController: UIViewController {

    @IBOutlet private weak var closeButton: UIButton!
    @IBOutlet private weak var headerLabel: UILabel!
    @IBOutlet private weak var loadingView: UIActivityIndicatorView!
    @IBOutlet private weak var scrollView: UIScrollView!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var groupStackView: UIStackView!
    @IBOutlet private weak var missingContainerView: UIView!
    @IBOutlet private weak var missingCardView: UIView!
    @IBOutlet private weak var missingTitleLabel: UILabel!
    @IBOutlet private weak var missingHintLabel: UILabel!
    @IBOutlet private weak var missingButton: UIButton!
    @IBOutlet private weak var emptyView: UIView!
    @IBOutlet private weak var emptyLabel: UILabel!
    @IBOutlet private weak var pickButton: UIButton!
    @IBOutlet private weak var addButton: UIButton!

    private let viewModel: ImportPhotosViewModel
    private lazy var ambientView = addAmbientView()
    private var hasStarted = false
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: ImportPhotosViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "ImportPhotosViewController", bundle: nil)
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
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !hasStarted else { return }
        hasStarted = true
        viewModel.start()
    }

    // MARK: - Actions

    @IBAction private func closeButtonTapped() {
        viewModel.close()
    }

    @IBAction private func missingButtonTapped() {
        viewModel.pickMissingPlace()
    }

    @IBAction private func pickButtonTapped() {
        viewModel.pick()
    }

    @IBAction private func addButtonTapped() {
        viewModel.add()
    }

    // MARK: - Setup

    private func setUpViews() {
        closeButton.configuration = .circle(symbol: "xmark")
        closeButton.accessibilityLabel = "Đóng"
        headerLabel.font = AppFont.semibold(17)
        missingCardView.applyCardStyle(cornerRadius: 28)
        missingTitleLabel.font = AppFont.semibold(17)
        missingHintLabel.font = AppFont.regular(15)
        emptyLabel.font = AppFont.regular(17)
        pickButton.configuration = .softCapsule(title: "Tự chọn ảnh")
        // Chừa chỗ cho nút Thêm
        scrollView.contentInset.bottom = 90
    }

    // MARK: - Content

    private func show(_ groups: [ImportPhotosViewModel.Group]) {
        groupStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (index, group) in groups.enumerated() {
            let view = ImportGroupView(
                group: group,
                loadImage: { [weak self] in await self?.viewModel.thumbnail(of: $0) },
                onToggle: { [weak self] in self?.viewModel.toggleGroup(at: index) }
            )
            groupStackView.addArrangedSubview(view)
        }
    }

    private func show(_ missing: ImportPhotosViewModel.Missing?) {
        missingContainerView.isHidden = missing == nil
        guard let missing else { return }
        missingTitleLabel.text = missing.title
        missingHintLabel.text = missing.hint
        missingButton.isHidden = missing.buttonTitle == nil
        missingButton.configuration = .softCapsule(title: missing.buttonTitle ?? "", font: AppFont.semibold(16))
    }

    private func show(_ state: ImportPhotosViewModel.State, count: Int) {
        var isAdding = false
        var isEmpty = false
        var isLoading = false
        var buttonTitle = "Thêm \(count) ảnh"
        switch state {
        case .loading: isLoading = true
        case .ready: break
        case .empty: isEmpty = true
        case .adding(let done, let total):
            isAdding = true
            buttonTitle = "Đang thêm \(done) trên \(total)"
        }
        isLoading ? loadingView.startAnimating() : loadingView.stopAnimating()
        scrollView.isHidden = isLoading || isEmpty
        scrollView.isUserInteractionEnabled = !isAdding
        emptyView.isHidden = !isEmpty
        closeButton.isHidden = isAdding
        addButton.isHidden = isLoading || isEmpty
        addButton.configuration = .capsule(title: buttonTitle)
        addButton.isEnabled = isAdding || count > 0
        addButton.isUserInteractionEnabled = !isAdding
    }

    // MARK: - Binding

    private func bindViewModel() {
        viewModel.$title
            .sink { [weak self] in self?.titleLabel.setTitle($0, size: 30, tracking: -0.035) }
            .store(in: &cancellables)
        viewModel.$ambientImage.sink { [weak self] in self?.ambientView.configure(with: $0) }.store(in: &cancellables)
        viewModel.$groups.sink { [weak self] in self?.show($0) }.store(in: &cancellables)
        viewModel.$missing.sink { [weak self] in self?.show($0) }.store(in: &cancellables)
        viewModel.$state.combineLatest(viewModel.$selectedCount)
            .sink { [weak self] in self?.show($0, count: $1) }
            .store(in: &cancellables)
    }
}
