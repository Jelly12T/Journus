import Foundation

struct MapLink {

    let name: String?
    let point: GeoPoint?

    private static let hosts = ["google.com", "google.com.vn", "goo.gl", "maps.apple.com", "maps.apple"]
    private static let coordinateKeys = ["ll", "coordinate", "q", "query", "destination", "daddr", "center"]
    private static let nameKeys = ["name", "q", "query", "address"]

    // MARK: - Find

    static func url(in text: String) -> URL? {
        let word = text.split(whereSeparator: \.isWhitespace).first { $0.lowercased().hasPrefix("http") }
        return word.flatMap { URL(string: String($0)) }
    }

    static func isSupported(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "https", let host = url.host()?.lowercased() else { return false }
        return hosts.contains { host == $0 || host.hasSuffix(".\($0)") }
    }

    // MARK: - Parse

    init(url link: URL) {
        let url = Self.withoutConsentPage(link)
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        func value(_ key: String) -> String? { items.first { $0.name == key }?.value }

        let text = url.absoluteString.removingPercentEncoding ?? url.absoluteString
        let fromQuery = Self.coordinateKeys.lazy.compactMap { value($0).flatMap(Self.point) }.first
        point = text.firstMatch(of: /!3d(-?\d+\.?\d*)!4d(-?\d+\.?\d*)/).flatMap { Self.point($0.1, $0.2) }
            ?? fromQuery
            ?? text.firstMatch(of: /@(-?\d+\.?\d*),(-?\d+\.?\d*)/).flatMap { Self.point($0.1, $0.2) }

        let parts = url.pathComponents
        let fromPath = parts.firstIndex(of: "place").flatMap { parts.indices.contains($0 + 1) ? parts[$0 + 1] : nil }
        let rawName = fromPath ?? Self.nameKeys.lazy.compactMap(value).first { Self.point($0) == nil }
        let cleanName = rawName?.replacingOccurrences(of: "+", with: " ").trimmingCharacters(in: .whitespaces)
        name = cleanName.flatMap { $0.isEmpty || $0.hasPrefix("@") || Self.point($0) != nil ? nil : $0 }
    }

    private static func withoutConsentPage(_ url: URL) -> URL {
        guard url.host() == "consent.google.com" else { return url }
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
        return items?.first { $0.name == "continue" }?.value.flatMap(URL.init) ?? url
    }

    private static func point(_ text: String) -> GeoPoint? {
        text.wholeMatch(of: /\s*(-?\d+\.?\d*)\s*,\s*(-?\d+\.?\d*)\s*/).flatMap { point($0.1, $0.2) }
    }

    private static func point(_ latitude: Substring, _ longitude: Substring) -> GeoPoint? {
        guard let latitude = Double(latitude), let longitude = Double(longitude),
              (-90...90).contains(latitude), (-180...180).contains(longitude) else { return nil }
        return GeoPoint(latitude: latitude, longitude: longitude)
    }
}
