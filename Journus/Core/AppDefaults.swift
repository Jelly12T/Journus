import Foundation

enum AppDefaults {
    static let tripNameMaxLength = 60
    static let captionMaxLength = 200
    static let tipMaxLength = 200
    static let commentMaxLength = 500
    static let expenseTitleMaxLength = 60
    // Số tiền tối đa 9 chữ số
    static let amountMaxDigits = 9
    // 15 phút mỗi lần bấm
    static let minuteStep = 15
    // 5 giây
    static let undoDelay: TimeInterval = 5
    // 7 ngày
    static let inviteLifetime: TimeInterval = 7 * 86_400
    // 5 giây sau khi rời app thì tính là gửi
    static let leaveDelay: TimeInterval = 5
    // 30 phút
    static let recentPlaceWindow: TimeInterval = 30 * 60
    // 60 giây
    nonisolated static let maxVideoDuration: TimeInterval = 60
    // 10 phút
    static let duplicateExpenseWindow: TimeInterval = 10 * 60
    // Đơn vị mét
    static let placeRadius: Double = 200
    static let nearbyPlaceDistance: Double = 50
    static let duplicatePlaceDistance: Double = 100
    // Cạnh dài, đơn vị pixel
    nonisolated static let lightPhotoSize = 2048
}
