import Foundation

final class PlacePickViewModel {

    private let dependency: Dependency<PlacePickData>
    private let router: PlacePickRouting

    var items: [PlacePickData.Item] { dependency.data.items }

    init(dependency: Dependency<PlacePickData>, router: PlacePickRouting) {
        self.dependency = dependency
        self.router = router
    }

    // MARK: - Actions

    func pick(at index: Int) {
        dependency.data.onPick(items[index].id)
        router.close()
    }
}
