import Foundation

final class HomeViewModel {

    private let dependency: Dependency<HomeData>
    private let router: HomeRouting

    init(dependency: Dependency<HomeData>, router: HomeRouting) {
        self.dependency = dependency
        self.router = router
    }
}
