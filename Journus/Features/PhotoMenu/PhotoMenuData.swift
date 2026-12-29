import Foundation

struct PhotoMenuData {

    struct Item {
        let title: String
        let symbol: String
        var isDanger = false
        let action: () -> Void
    }

    let items: [Item]
}
