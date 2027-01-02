import Combine
import UIKit

final class LoosePhotosViewController: UIViewController {

    @IBOutlet private weak var backButton: UIButton!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var collectionView: UICollectionView!
    @IBOutlet private weak var emptyLabel: UILabel!
    @IBOutlet private weak var fadeView: GradientView!
    @IBOutlet private weak var barStackView: UIStackView!
    @IBOutlet private weak var removeButton: UIButton!
    @IBOutlet private weak var moveButton: UIButton!
    @IBOutlet private weak var undoView: UIView!
    @IBOutlet private weak var undoLabel: UILabel!
    @IBOutlet private weak var undoButton: UIButton!

    private let viewModel: LoosePhotosViewModel
    private lazy var ambientView = addAmbientView()
    private var sections: [LoosePhotosViewModel.Section] = []
    private var ambientPhotoID: UUID?
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: LoosePhotosViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "LoosePhotosViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        ambientView.configure(with: nil)
        setUpViews()
        setUpCollection()
        bindViewModel()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        viewModel.refresh()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        viewModel.finishChange()
    }

    // MARK: - Actions

    @IBAction private func backButtonTapped() {
        viewModel.close()
    }

    @IBAction private func removeButtonTapped() {
        viewModel.removeSelected()
    }

    @IBAction private func moveButtonTapped() {
        viewModel.pickTrip()
    }

    @IBAction private func undoButtonTapped() {
        viewModel.undo()
    }

    // MARK: - Setup

    private func setUpViews() {
        backButton.configuration = .circle(symbol: "chevron.left")
        backButton.accessibilityLabel = "Quay lại"
        titleLabel.font = AppFont.semibold(17)
        emptyLabel.font = AppFont.regular(17)
        fadeView.configure(from: .background.withAlphaComponent(0), to: .background, end: 0.7)
        removeButton.configuration = .circle(symbol: "trash", pointSize: 20, background: .soft, foreground: .danger)
        removeButton.accessibilityLabel = "Xoá ảnh đã chọn"
        undoView.applyFloatingGlass(cornerRadius: 28)
        undoLabel.font = AppFont.regular(16)
        undoButton.configuration = .text("Hoàn tác", font: AppFont.semibold(16), foreground: .stamp)
    }

    private func setUpCollection() {
        collectionView.register(LoosePhotoCell.self, forCellWithReuseIdentifier: LoosePhotoCell.reuseID)
        collectionView.register(
            LooseDayHeaderView.self,
            forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader,
            withReuseIdentifier: LooseDayHeaderView.reuseID
        )
        collectionView.collectionViewLayout = makeLayout()
        // Chừa chỗ cho hàng nút và dải Hoàn tác
        collectionView.contentInset.bottom = 156
        collectionView.dataSource = self
        collectionView.delegate = self
    }

    private func makeLayout() -> UICollectionViewLayout {
        let columns = 3
        let gap: CGFloat = 6
        let sideInset: CGFloat = 12
        return UICollectionViewCompositionalLayout { _, environment in
            let width = environment.container.effectiveContentSize.width - sideInset * 2
            let side = (width - gap * CGFloat(columns - 1)) / CGFloat(columns)
            let item = NSCollectionLayoutItem(layoutSize: .init(widthDimension: .absolute(side), heightDimension: .absolute(side)))
            let group = NSCollectionLayoutGroup.horizontal(
                layoutSize: .init(widthDimension: .fractionalWidth(1), heightDimension: .absolute(side)),
                subitems: [item]
            )
            group.interItemSpacing = .fixed(gap)
            let section = NSCollectionLayoutSection(group: group)
            section.interGroupSpacing = gap
            section.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: sideInset, bottom: 20, trailing: sideInset)
            section.boundarySupplementaryItems = [NSCollectionLayoutBoundarySupplementaryItem(
                layoutSize: .init(widthDimension: .fractionalWidth(1), heightDimension: .absolute(46)),
                elementKind: UICollectionView.elementKindSectionHeader,
                alignment: .top
            )]
            return section
        }
    }

    // MARK: - Content

    private func show(_ sections: [LoosePhotosViewModel.Section]) {
        self.sections = sections
        emptyLabel.isHidden = !sections.isEmpty
        barStackView.isHidden = sections.isEmpty
        fadeView.isHidden = sections.isEmpty
        collectionView.reloadData()
        showAmbient(of: sections.first?.photos.first)
    }

    private func showAmbient(of photo: Photo?) {
        guard let photo, photo.id != ambientPhotoID else { return }
        ambientPhotoID = photo.id
        Task { [weak self] in
            let image = await self?.viewModel.image(for: photo)
            self?.ambientView.configure(with: image)
        }
    }

    private func showSelection() {
        for path in collectionView.indexPathsForVisibleItems {
            guard let cell = collectionView.cellForItem(at: path) as? LoosePhotoCell else { continue }
            cell.showSelected(viewModel.selectedIDs.contains(sections[path.section].photos[path.item].id))
        }
        let kind = UICollectionView.elementKindSectionHeader
        for path in collectionView.indexPathsForVisibleSupplementaryElements(ofKind: kind) {
            let header = collectionView.supplementaryView(forElementKind: kind, at: path) as? LooseDayHeaderView
            header?.showSelected(viewModel.isSelected(sections[path.section]))
        }
        removeButton.isHidden = viewModel.selectedIDs.isEmpty
        moveButton.configuration = .capsule(title: viewModel.moveTitle)
    }

    private func show(_ notice: String?) {
        undoView.isHidden = notice == nil
        guard let notice else { return }
        undoLabel.text = notice
        UIAccessibility.post(notification: .announcement, argument: notice)
    }

    // MARK: - Binding

    private func bindViewModel() {
        viewModel.$sections
            .receive(on: RunLoop.main)
            .sink { [weak self] in self?.show($0) }
            .store(in: &cancellables)

        viewModel.$selectedIDs
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.showSelection() }
            .store(in: &cancellables)

        viewModel.$notice
            .sink { [weak self] in self?.show($0) }
            .store(in: &cancellables)
    }
}

// MARK: - UICollectionViewDataSource

extension LoosePhotosViewController: UICollectionViewDataSource {

    func numberOfSections(in collectionView: UICollectionView) -> Int {
        sections.count
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        sections[section].photos.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: LoosePhotoCell.reuseID, for: indexPath)
        let photo = sections[indexPath.section].photos[indexPath.item]
        (cell as? LoosePhotoCell)?.configure(with: photo, time: viewModel.timeText(of: photo)) { [weak self] in
            await self?.viewModel.image(for: photo)
        }
        (cell as? LoosePhotoCell)?.showSelected(viewModel.selectedIDs.contains(photo.id))
        return cell
    }

    func collectionView(
        _ collectionView: UICollectionView,
        viewForSupplementaryElementOfKind kind: String,
        at indexPath: IndexPath
    ) -> UICollectionReusableView {
        let view = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: LooseDayHeaderView.reuseID, for: indexPath)
        let section = sections[indexPath.section]
        (view as? LooseDayHeaderView)?.configure(title: section.day.longText) { [weak self] in
            self?.viewModel.toggle(section)
        }
        (view as? LooseDayHeaderView)?.showSelected(viewModel.isSelected(section))
        return view
    }
}

// MARK: - UICollectionViewDelegate

extension LoosePhotosViewController: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        viewModel.toggle(sections[indexPath.section].photos[indexPath.item])
    }
}
