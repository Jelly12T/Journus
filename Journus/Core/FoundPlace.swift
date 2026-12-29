import Foundation

struct FoundPlace: Identifiable {
    let name: String
    let address: String?
    let point: GeoPoint
    var mapRef: String?
    var isStay = false
    var timeZone: TimeZone?

    var id: String { mapRef ?? "\(name)|\(point.latitude),\(point.longitude)" }
}

// MARK: - String

extension String {
    var searchKey: String {
        folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "vi_VN"))
            .replacingOccurrences(of: "đ", with: "d")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
