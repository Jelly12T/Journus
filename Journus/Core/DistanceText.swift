import Foundation

enum DistanceText {
    static func text(for meters: Double) -> String {
        if meters <= AppDefaults.placeRadius { return "Ngay chỗ bạn" }
        if meters < 1000 { return "Cách \(Int((meters / 10).rounded()) * 10) m" }
        let kilometers = meters / 1000
        let text = kilometers < 10 ? String(format: "%.1f", kilometers) : String(format: "%.0f", kilometers)
        return "Cách \(text.replacingOccurrences(of: ".0", with: "").replacingOccurrences(of: ".", with: ",")) km"
    }
}
