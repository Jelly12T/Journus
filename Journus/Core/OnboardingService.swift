import Foundation
import UserNotifications
import WidgetKit

protocol OnboardingServicing: AnyObject {
    func requestNotifications() async
    func shouldShowWidgetHint() async -> Bool
    func markWidgetHintShown()
    var hasRecordedVideo: Bool { get set }
}

// MARK: - OnboardingService

final class OnboardingService: OnboardingServicing {

    private let defaults: UserDefaults
    private let widgetHintKey = "onboarding.widgetHintShown"
    private let recordedVideoKey = "onboarding.hasRecordedVideo"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var hasRecordedVideo: Bool {
        get { defaults.bool(forKey: recordedVideoKey) }
        set { defaults.set(newValue, forKey: recordedVideoKey) }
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
