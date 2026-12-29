import Foundation

struct PlacePickData {

    struct Item {
        let id: UUID
        let name: String
        let detail: String?
        let isSelected: Bool
    }

    let items: [Item]
    let onPick: (UUID) -> Void
}
