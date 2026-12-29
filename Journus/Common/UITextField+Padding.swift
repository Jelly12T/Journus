import UIKit

extension UITextField {
    func setPadding(_ width: CGFloat) {
        let frame = CGRect(x: 0, y: 0, width: width, height: 1)
        leftView = UIView(frame: frame)
        leftViewMode = .always
        rightView = UIView(frame: frame)
        rightViewMode = .always
    }
}
