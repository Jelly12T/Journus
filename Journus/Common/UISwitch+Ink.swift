import UIKit

extension UISwitch {

    func applyInkStyle() {
        onTintColor = .ink
        updateThumb()
    }

    func updateThumb() {
        thumbTintColor = isOn ? .onInk : .ink
    }
}
