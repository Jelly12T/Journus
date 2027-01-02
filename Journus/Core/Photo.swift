import Foundation

struct Photo: Codable, Identifiable {

    enum Kind: String, Codable {
        case photo
        case video
    }

    enum Visibility: String, Codable {
        case group
        case onlyMe
    }

    enum Upload: String, Codable {
        case queued
        case uploading
        case done
        case failed
    }

    enum Source: String, Codable {
        case camera
        case lockScreen
        case library
    }

    let id: UUID
    var tripID: UUID?
    var placeID: UUID?
    var isPlaceChosenByUser = false
    var authorID: String?
    let takenAt: Date
    let timeZoneID: String
    let point: GeoPoint?
    var caption = ""
    var visibility: Visibility
    var releaseAt: Date?
    var upload: Upload = .queued
    let source: Source
    var assetID: String?
    private var kindValue: Kind?
    private var draftValue: Bool?
    private var exportedValue: Bool?

    init(
        kind: Kind,
        tripID: UUID?,
        authorID: String?,
        takenAt: Date,
        timeZone: TimeZone = .current,
        point: GeoPoint?,
        visibility: Visibility,
        source: Source = .camera
    ) {
        id = UUID()
        kindValue = kind
        draftValue = true
        self.tripID = tripID
        self.authorID = authorID
        self.takenAt = takenAt
        timeZoneID = timeZone.identifier
        self.point = point
        self.visibility = visibility
        self.source = source
    }

    var kind: Kind { kindValue ?? .photo }

    var isDraft: Bool {
        get { draftValue ?? false }
        set { draftValue = newValue }
    }

    var isExported: Bool {
        get { exportedValue ?? false }
        set { exportedValue = newValue }
    }

    var timeZone: TimeZone { TimeZone(identifier: timeZoneID) ?? .current }
    var isWaitingToSend: Bool { visibility == .group && releaseAt != nil && upload != .done }

    func isVisible(to userID: String?) -> Bool {
        !isDraft && (visibility == .group || authorID == userID)
    }

    var stampText: String {
        let parts = Calendar.gregorian(in: timeZone).dateComponents([.day, .month, .year, .hour, .minute], from: takenAt)
        return String(
            format: "%02d.%02d.%02d %02d:%02d",
            parts.day ?? 0, parts.month ?? 0, (parts.year ?? 0) % 100, parts.hour ?? 0, parts.minute ?? 0
        )
    }
}
