import Foundation

final class WidgetHintViewModel {

    private let dependency: Dependency<WidgetHintData>
    private let router: WidgetHintRouting

    init(dependency: Dependency<WidgetHintData>, router: WidgetHintRouting) {
        self.dependency = dependency
        self.router = router
    }

    var buttonTitle: String { dependency.data.tripID == nil ? "Xong" : "Vào chuyến" }

    // MARK: - Actions

    func didShow() {
        dependency.services.onboarding.markWidgetHintShown()
    }

    func openTrip() {
        guard let tripID = dependency.data.tripID else { return router.close() }
        router.openTrip(with: dependency.with(TripData(tripID: tripID)))
    }
}
