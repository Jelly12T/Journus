import Combine
import Foundation

struct TripPhotosData {
    let tripID: UUID
    let focusPhoto: AnyPublisher<UUID?, Never>
    let onCapture: () -> Void
}
