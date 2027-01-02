import Combine
import UIKit

final class TripPhotosViewController: UIViewController {

    @IBOutlet private weak var emptyControl: UIControl!
    @IBOutlet private weak var emptyLabel: UILabel!
    @IBOutlet private weak var listView: UIView!
    @IBOutlet private weak var headerStackView: UIStackView!
    @IBOutlet private weak var recapBoxView: UIView!
    @IBOutlet private weak var recapBannerView: RecapBannerView!
    @IBOutlet private weak var countLabel: UILabel!
    @IBOutlet private weak var authorStackView: UIStackView!
    @IBOutlet private weak var collectionView: UICollectionView!
    @IBOutlet private weak var noneLabel: UILabel!

    private let viewModel: TripPhotosViewModel
    private static let gap: CGFloat = 6
    private static let sideInset: CGFloat = 12
    private static let sectionSpacing: CGFloat = 14
    private static let heroHeight: CGFloat = 330

    private var sections: [PhotoSection] = []
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: TripPhotosViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "TripPhotosViewController", bundle: nil)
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

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        viewModel.refresh()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        fitHeader()
        scrollToFocus()
    }

    // MARK: - Actions

    @IBAction private func emptyControlTapped() {
        viewModel.capture()
    }

    @IBAction private func recapBannerTapped() {
        viewModel.openRecap()
    }

    // MARK: - Setup

    private func setUpViews() {
        emptyControl.applyCardStyle(cornerRadius: 40)
        emptyControl.isAccessibilityElement = true
        emptyControl.accessibilityTraits = .button
        emptyControl.accessibilityLabel = emptyLabel.text
        emptyLabel.font = AppFont.semibold(20)
        countLabel.font = AppFont.regular(15)
        noneLabel.font = AppFont.regular(17)

        collectionView.register(PhotoCell.self, forCellWithReuseIdentifier: PhotoCell.reuseID)
        collectionView.collectionViewLayout = makeLayout()
        // Chừa chỗ cho nút máy ảnh
        collectionView.contentInset.bottom = 130
        collectionView.dataSource = self
        collectionView.delegate = self
        setUpHeader()
    }

    // Đầu trang nằm trong lưới ảnh để cuộn theo ảnh. Đặt bằng frame vì ràng buộc vào lưới thì nó đứng yên khi cuộn
    private func setUpHeader() {
        headerStackView.translatesAutoresizingMaskIntoConstraints = true
        collectionView.addSubview(headerStackView)
        noneLabel.topAnchor.constraint(equalTo: headerStackView.bottomAnchor, constant: 60).isActive = true
    }

    private func fitHeader() {
        let width = collectionView.bounds.width
        let height = headerStackView.systemLayoutSizeFitting(
            CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        ).height
        headerStackView.frame = CGRect(x: 0, y: -height, width: width, height: height)
        guard collectionView.contentInset.top != height else { return }
        let isAtTop = collectionView.contentOffset.y <= -collectionView.contentInset.top
        collectionView.contentInset.top = height
        if isAtTop { collectionView.contentOffset.y = -height }
    }

    private func makeLayout() -> UICollectionViewLayout {
        UICollectionViewCompositionalLayout { [weak self] index, environment in
            let rows = self.flatMap { $0.sections.indices.contains(index) ? $0.sections[index].rows : nil } ?? []
            let frames = Self.frames(rows: rows, width: environment.container.effectiveContentSize.width - Self.sideInset * 2)
            let height = frames.last?.maxY ?? 1
            let group = NSCollectionLayoutGroup.custom(
                layoutSize: .init(widthDimension: .fractionalWidth(1), heightDimension: .absolute(height))
            ) { _ in frames.map { NSCollectionLayoutGroupCustomItem(frame: $0) } }
            let section = NSCollectionLayoutSection(group: group)
            section.contentInsets = NSDirectionalEdgeInsets(
                top: 0,
                leading: Self.sideInset,
                bottom: Self.sectionSpacing,
                trailing: Self.sideInset
            )
            return section
        }
    }

    private static func frames(rows: [Int], width: CGFloat) -> [CGRect] {
        var frames = [CGRect(x: 0, y: 0, width: width, height: heroHeight)]
        var y = heroHeight + gap
        for count in rows {
            let height = height(ofRow: count)
            let itemWidth = (width - gap * CGFloat(count - 1)) / CGFloat(count)
            for column in 0..<count {
                frames.append(CGRect(x: CGFloat(column) * (itemWidth + gap), y: y, width: itemWidth, height: height))
            }
            y += height + gap
        }
        return frames
    }

    private static func height(ofRow count: Int) -> CGFloat {
        switch count {
        case 1: 220
        case 2: 172
        default: 118
        }
    }

    // MARK: - Content

    private func show(_ sections: [PhotoSection]) {
        self.sections = sections
        countLabel.text = viewModel.countText
        noneLabel.isHidden = !sections.isEmpty
        collectionView.reloadData()
        view.setNeedsLayout()
    }

    private func show(_ authors: [TripPhotosViewModel.Author]) {
        authorStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for author in authors {
            let avatar = AvatarView(frame: CGRect(x: 4, y: 4, width: 36, height: 36))
            avatar.configure(initial: author.initial, isHighlighted: author.isSelected)
            if !author.isSelected { avatar.backgroundColor = .white.withAlphaComponent(0.16) }
            let button = UIButton(primaryAction: UIAction { [weak self] _ in self?.viewModel.toggleAuthor(author) })
            button.addSubview(avatar)
            button.widthAnchor.constraint(equalToConstant: 44).isActive = true
            button.accessibilityLabel = "Ảnh của \(author.name)"
            button.isSelected = author.isSelected
            authorStackView.addArrangedSubview(button)
        }
    }

    private func scrollToFocus() {
        guard collectionView.bounds.height > 0, collectionView.numberOfSections == sections.count,
              let path = viewModel.takeFocusPath(in: sections) else { return }
        collectionView.layoutIfNeeded()
        collectionView.scrollToItem(at: path, at: .centeredVertically, animated: false)
    }

    // MARK: - Binding

    private func bindViewModel() {
        viewModel.$isEmpty
            .sink { [weak self] isEmpty in
                self?.emptyControl.isHidden = !isEmpty
                self?.listView.isHidden = isEmpty
            }
            .store(in: &cancellables)

        viewModel.$recapPhotos
            .sink { [weak self] photos in
                self?.recapBoxView.isHidden = photos.isEmpty
                self?.recapBannerView.configure(with: photos) { [weak self] in await self?.viewModel.image(for: $0) }
                self?.view.setNeedsLayout()
            }
            .store(in: &cancellables)

        viewModel.$authors
            .sink { [weak self] in self?.show($0) }
            .store(in: &cancellables)

        viewModel.$sections
            .receive(on: RunLoop.main)
            .sink { [weak self] in self?.show($0) }
            .store(in: &cancellables)
    }
}

// MARK: - UICollectionViewDataSource

extension TripPhotosViewController: UICollectionViewDataSource {

    func numberOfSections(in collectionView: UICollectionView) -> Int {
        sections.count
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        sections[section].photos.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: PhotoCell.reuseID, for: indexPath)
        let section = sections[indexPath.section]
        let photo = section.photos[indexPath.item]
        (cell as? PhotoCell)?.configure(
            with: photo,
            title: indexPath.item == 0 ? section.title : nil,
            time: viewModel.timeText(of: photo)
        ) { [weak self] in await self?.viewModel.image(for: photo) }
        return cell
    }
}

// MARK: - UICollectionViewDelegate

extension TripPhotosViewController: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        viewModel.openPhoto(sections[indexPath.section].photos[indexPath.item])
    }
}
