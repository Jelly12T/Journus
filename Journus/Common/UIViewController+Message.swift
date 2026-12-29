import UIKit

extension UIViewController {
    func showMessage(_ message: String, onClose: (() -> Void)? = nil) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in onClose?() })
        present(alert, animated: true)
    }
}
