import UIKit

nonisolated extension UIImage {

    // Cắt vừa khít khung, lấy phần giữa ảnh. iOS không vẽ widget nếu ảnh lớn hơn khung quá nhiều
    func cropped(toFill size: CGSize) -> UIImage {
        guard size.width > 0, size.height > 0, self.size.width > 0, self.size.height > 0 else { return self }
        let ratio = max(size.width / self.size.width, size.height / self.size.height)
        let fill = CGSize(width: self.size.width * ratio, height: self.size.height * ratio)
        let origin = CGPoint(x: (size.width - fill.width) / 2, y: (size.height - fill.height) / 2)
        let format = UIGraphicsImageRendererFormat.preferred()
        format.opaque = true
        format.preferredRange = .standard
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            draw(in: CGRect(origin: origin, size: fill))
        }
    }
}
