import Foundation

struct ClaimNameData {
    let names: [UnclaimedName]
    let onPick: (UnclaimedName?) -> Void
}
