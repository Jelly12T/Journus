import Foundation

final class WidgetHintViewModel {

    private let dependency: Dependency<WidgetHintData>
    private let router: WidgetHintRouting

    init(dependency: Dependency<WidgetHintData>, router: WidgetHintRouting) {
        self.dependency = dependency
        self.router = router
    }

    // MARK: - Actions

    func didShow() {
        dependency.services.onboarding.markWidgetHintShown()
    }

    func openTrip() {
        router.openTrip()
    }
}
