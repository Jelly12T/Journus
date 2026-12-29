import Foundation

enum DistanceText {
    static func text(for meters: Double) -> String {
        if meters <= AppDefaults.placeRadius { return "Ngay chỗ bạn" }
        return "Cách \(short(for: meters))"
    }

    static func short(for meters: Double) -> String {
        if meters < 1000 { return "\(Int((meters / 10).rounded()) * 10) m" }
        let kilometers = meters / 1000
        let text = kilometers < 10 ? String(format: "%.1f", kilometers) : String(format: "%.0f", kilometers)
        return "\(text.replacingOccurrences(of: ".0", with: "").replacingOccurrences(of: ".", with: ",")) km"
    }
}
