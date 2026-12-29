import Foundation

final class TripMoneyViewModel {

    private let dependency: Dependency<TripMoneyData>
    private let router: TripMoneyRouting

    init(dependency: Dependency<TripMoneyData>, router: TripMoneyRouting) {
        self.dependency = dependency
        self.router = router
    }
}
