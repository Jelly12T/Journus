import Foundation

enum AppDefaults {
    static let tripNameMaxLength = 60
    static let captionMaxLength = 200
    // 7 ngày
    static let inviteLifetime: TimeInterval = 7 * 86_400
    // 5 giây sau khi rời app thì tính là gửi
    static let leaveDelay: TimeInterval = 5
    // 30 phút
    static let recentPlaceWindow: TimeInterval = 30 * 60
    // 60 giây
    nonisolated static let maxVideoDuration: TimeInterval = 60
    // Đơn vị mét
    static let placeRadius: Double = 200
    static let nearbyPlaceDistance: Double = 50
    // Cạnh dài, đơn vị pixel
    nonisolated static let lightPhotoSize = 2048
}
