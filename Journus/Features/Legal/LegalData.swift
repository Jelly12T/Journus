import Foundation

struct LegalData {

    enum Document: String {
        case terms
        case privacy

        var title: String {
            switch self {
            case .terms: "Điều khoản"
            case .privacy: "Quyền riêng tư"
            }
        }
    }

    let document: Document
}
