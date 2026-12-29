import UIKit

final class HoldGesture: UILongPressGestureRecognizer {

    private let onHold: () -> Void

    init(onHold: @escaping () -> Void) {
        self.onHold = onHold
        super.init(target: nil, action: nil)
        // Nửa giây
        minimumPressDuration = 0.5
        addTarget(self, action: #selector(changed))
    }

    @objc private func changed() {
        guard state == .began else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        onHold()
    }
}
