import Foundation

struct TripPhotosData {
    let tripID: UUID
    let focusPhotoID: UUID?
    let onCapture: () -> Void
}
