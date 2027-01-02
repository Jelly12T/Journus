import Foundation

enum NotificationTopic: String, CaseIterable {
    case photos
    case expenses
    case reminders

    var title: String {
        switch self {
        case .photos: "Ảnh và bình luận"
        case .expenses: "Chi tiêu"
        case .reminders: "Nhắc chuyến và hồi ức"
        }
    }

    var hint: String {
        switch self {
        case .photos: "Bạn bè vừa chụp, vừa nhắn"
        case .expenses: "Khoản mới, ai đã trả"
        case .reminders: "Mai đi, gom ảnh, hồi ức xong"
        }
    }
}

// MARK: - NotificationSettingsStoring

protocol NotificationSettingsStoring: AnyObject {
    func isOn(_ topic: NotificationTopic) -> Bool
    func set(_ topic: NotificationTopic, isOn: Bool)
    func reset()
}

// MARK: - NotificationSettingsStore

final class NotificationSettingsStore: NotificationSettingsStoring {

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func isOn(_ topic: NotificationTopic) -> Bool {
        defaults.object(forKey: key(of: topic)) as? Bool ?? true
    }

    func set(_ topic: NotificationTopic, isOn: Bool) {
        defaults.set(isOn, forKey: key(of: topic))
    }

    func reset() {
        NotificationTopic.allCases.forEach { defaults.removeObject(forKey: key(of: $0)) }
    }

    private func key(of topic: NotificationTopic) -> String {
        "notifications.\(topic.rawValue)"
    }
}
