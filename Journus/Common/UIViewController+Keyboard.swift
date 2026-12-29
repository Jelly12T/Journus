import Combine
import UIKit

extension UIViewController {

    func avoidKeyboard(with constraint: NSLayoutConstraint, minimum: CGFloat, spacing: CGFloat) -> AnyCancellable {
        NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)
            .sink { [weak self, weak constraint] notification in
                guard let self, let info = notification.userInfo,
                      let screenFrame = info[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
                let overlap = view.bounds.maxY - view.safeAreaInsets.bottom - view.convert(screenFrame, from: nil).minY
                constraint?.constant = max(minimum, overlap + spacing)
                let duration = info[UIResponder.keyboardAnimationDurationUserInfoKey] as? TimeInterval ?? 0
                UIView.animate(withDuration: duration) { self.view.layoutIfNeeded() }
            }
    }
}
