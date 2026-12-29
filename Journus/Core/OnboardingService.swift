import Foundation
import UserNotifications
import WidgetKit

protocol OnboardingServicing: AnyObject {
    func requestNotifications() async
    func shouldShowWidgetHint() async -> Bool
    func markWidgetHintShown()
}

// MARK: - OnboardingService

final class OnboardingService: OnboardingServicing {

    private let defaults: UserDefaults
    private let widgetHintKey = "onboarding.widgetHintShown"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func requestNotifications() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
    }

    func shouldShowWidgetHint() async -> Bool {
        guard !defaults.bool(forKey: widgetHintKey) else { return false }
        return await !hasInstalledWidget()
    }

    func markWidgetHintShown() {
        defaults.set(true, forKey: widgetHintKey)
    }

    private func hasInstalledWidget() async -> Bool {
        await withCheckedContinuation { continuation in
            WidgetCenter.shared.getCurrentConfigurations { @Sendable result in
                let widgets = (try? result.get()) ?? []
                continuation.resume(returning: !widgets.isEmpty)
            }
        }
    }
}
