import Foundation

struct InviteLink {

    let token: String

    init?(url: URL) {
        let token = url.lastPathComponent
        guard url.scheme?.lowercased() == "journus", url.host() == "invite", !token.isEmpty, token != "/" else { return nil }
        self.token = token
    }

    init?(text: String) {
        guard let url = URL(string: text.trimmingCharacters(in: .whitespacesAndNewlines)) else { return nil }
        self.init(url: url)
    }
}
