import UIKit

extension UIViewController {
    func showMessage(_ message: String, onClose: (() -> Void)? = nil) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in onClose?() })
        present(alert, animated: true)
    }

    // MARK: - Confirm

    func confirm(title: String, message: String?, action: String, cancel: String, onConfirm: @escaping () -> Void) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        let confirm = UIAlertAction(title: action, style: .default) { _ in onConfirm() }
        alert.addAction(UIAlertAction(title: cancel, style: .cancel))
        alert.addAction(confirm)
        alert.preferredAction = confirm
        present(alert, animated: true)
    }

    // MARK: - Display name

    func askDisplayName() async -> String? {
        await withCheckedContinuation { continuation in
            let alert = UIAlertController(title: "Mọi người gọi bạn là gì?", message: nil, preferredStyle: .alert)
            let done = UIAlertAction(title: "Xong", style: .default) { [weak alert] _ in
                let name = alert?.textFields?.first?.text?.trimmingCharacters(in: .whitespacesAndNewlines)
                continuation.resume(returning: name)
            }
            done.isEnabled = false
            alert.addTextField { field in
                field.placeholder = "Tên của bạn"
                field.textContentType = .givenName
                field.autocapitalizationType = .words
                field.addAction(UIAction { [weak field, weak done] _ in
                    let text = field?.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    done?.isEnabled = !text.isEmpty
                }, for: .editingChanged)
            }
            alert.addAction(UIAlertAction(title: "Huỷ", style: .cancel) { _ in
                continuation.resume(returning: nil)
            })
            alert.addAction(done)
            self.present(alert, animated: true)
        }
    }
}
