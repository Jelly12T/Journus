import Foundation

final class PhotoMenuViewModel {

    private let dependency: Dependency<PhotoMenuData>
    private let router: PhotoMenuRouting

    var items: [PhotoMenuData.Item] { dependency.data.items }

    init(dependency: Dependency<PhotoMenuData>, router: PhotoMenuRouting) {
        self.dependency = dependency
        self.router = router
    }

    // MARK: - Actions

    func pick(_ item: PhotoMenuData.Item) {
        router.close(completion: item.action)
    }
}
