import Foundation

struct ClaimNameData {
    let names: [UnclaimedName]
    let firstColorIndex: Int
    let onPick: (UnclaimedName?) -> Void
}
