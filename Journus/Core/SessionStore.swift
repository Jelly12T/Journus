import Foundation

struct User: Codable {
    let id: String
    var displayName: String?
    var provider: AuthProvider?
}

// MARK: - SessionStoring

protocol SessionStoring: AnyObject {
    var user: User? { get set }
}

// MARK: - SessionStore

final class SessionStore: SessionStoring {

    private let defaults: UserDefaults
    private let key = "session.user"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var user: User? {
        get {
            defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(User.self, from: $0) }
        }
        set {
            defaults.set(newValue.flatMap { try? JSONEncoder().encode($0) }, forKey: key)
        }
    }
}
