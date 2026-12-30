import Combine
import UIKit

final class PhotoDetailViewController: UIViewController {

    @IBOutlet private weak var closeButton: UIButton!
    @IBOutlet private weak var positionLabel: UILabel!
    @IBOutlet private weak var menuButton: UIButton!
    @IBOutlet private weak var collectionView: UICollectionView!
    @IBOutlet private weak var captionLabel: UILabel!
    @IBOutlet private weak var authorLabel: UILabel!
    @IBOutlet private weak var likeButton: UIButton!
    @IBOutlet private weak var commentButton: UIButton!
    @IBOutlet private weak var shareButton: UIButton!

    private let viewModel: PhotoDetailViewModel
    private let layout = UICollectionViewFlowLayout()
    private var photos: [Photo] = []
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: PhotoDetailViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "PhotoDetailViewController", bundle: nil)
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

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard layout.itemSize != collectionView.bounds.size else { return }
        layout.itemSize = collectionView.bounds.size
        scrollToCurrent()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        collectionView.visibleCells.forEach { ($0 as? PhotoPageCell)?.stop() }
    }

    // MARK: - Actions

    @IBAction private func closeButtonTapped() {
        viewModel.close()
    }

    @IBAction private func menuButtonTapped() {
        viewModel.openMenu()
    }

    @IBAction private func likeButtonTapped() {
        viewModel.toggleLike()
    }

    @IBAction private func commentButtonTapped() {
        viewModel.openComments()
    }

    @IBAction private func shareButtonTapped() {
        viewModel.share()
    }

    // MARK: - Setup

    private func setUpViews() {
        closeButton.configuration = .circle(symbol: "xmark")
        closeButton.accessibilityLabel = "Đóng"
        menuButton.configuration = .circle(symbol: "ellipsis")
        menuButton.accessibilityLabel = "Tuỳ chọn ảnh"
        shareButton.configuration = .capsule(title: "Chia sẻ", symbol: "square.and.arrow.up")
        positionLabel.font = AppFont.mono(15)
        captionLabel.font = AppFont.semibold(19)
        authorLabel.font = AppFont.regular(15)

        layout.scrollDirection = .horizontal
        layout.minimumLineSpacing = 0
        layout.minimumInteritemSpacing = 0
        collectionView.collectionViewLayout = layout
        collectionView.isPagingEnabled = true
        collectionView.register(PhotoPageCell.self, forCellWithReuseIdentifier: PhotoPageCell.reuseID)
        collectionView.dataSource = self
        collectionView.delegate = self
    }

    // MARK: - Content

    private func show(_ photos: [Photo]) {
        let isSame = photos.map(\.id) == self.photos.map(\.id)
        self.photos = photos
        guard !isSame else { return }
        collectionView.reloadData()
        scrollToCurrent()
    }

    private func scrollToCurrent() {
        guard collectionView.bounds.width > 0, photos.indices.contains(viewModel.currentIndex) else { return }
        collectionView.layoutIfNeeded()
        collectionView.contentOffset.x = CGFloat(viewModel.currentIndex) * collectionView.bounds.width
    }

    private func show(_ content: PhotoDetailViewModel.Content) {
        positionLabel.text = content.position
        captionLabel.text = content.caption
        captionLabel.isHidden = content.caption.isEmpty
        authorLabel.text = content.author
        menuButton.isHidden = !content.showsMenu

        likeButton.configuration = pill("\(content.likeCount)", symbol: content.isLiked ? "heart.fill" : "heart", isActive: content.isLiked)
        likeButton.accessibilityLabel = content.isLiked ? "Bỏ tim" : "Thả tim"
        likeButton.accessibilityValue = "\(content.likeCount)"
        commentButton.configuration = pill("\(content.commentCount)", symbol: "bubble.left", isActive: false)
        commentButton.accessibilityLabel = "\(content.commentCount) bình luận"
    }

    private func pill(_ title: String, symbol: String, isActive: Bool) -> UIButton.Configuration {
        var configuration = UIButton.Configuration.capsule(title: title, foreground: .ink).onGlass(.floating)
        configuration.image = UIImage(systemName: symbol)?
            .withTintColor(isActive ? .brand : .ink, renderingMode: .alwaysOriginal)
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20)
        return configuration
    }

    // MARK: - Binding

    private func bindViewModel() {
        viewModel.$photos.sink { [weak self] in self?.show($0) }.store(in: &cancellables)
        viewModel.$content.compactMap { $0 }.sink { [weak self] in self?.show($0) }.store(in: &cancellables)
    }
}

// MARK: - UICollectionViewDataSource

extension PhotoDetailViewController: UICollectionViewDataSource {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        photos.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: PhotoPageCell.reuseID, for: indexPath)
        let photo = photos[indexPath.item]
        (cell as? PhotoPageCell)?.configure(with: photo, videoURL: viewModel.videoURL(of: photo)) { [weak self] in
            await self?.viewModel.image(for: photo)
        }
        return cell
    }
}

// MARK: - UICollectionViewDelegate

extension PhotoDetailViewController: UICollectionViewDelegate {

    func collectionView(_ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        (cell as? PhotoPageCell)?.play()
    }

    func collectionView(_ collectionView: UICollectionView, didEndDisplaying cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        (cell as? PhotoPageCell)?.stop()
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        guard scrollView.isDragging || scrollView.isDecelerating, scrollView.bounds.width > 0 else { return }
        viewModel.show(at: Int((scrollView.contentOffset.x / scrollView.bounds.width).rounded()))
    }
}
