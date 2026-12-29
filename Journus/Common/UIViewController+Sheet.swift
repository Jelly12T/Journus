import UIKit

extension UIViewController {
    func fitSheetToContent(width: CGFloat) {
        let height = view.systemLayoutSizeFitting(
            CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        ).height
        sheetPresentationController?.detents = [.custom { _ in height }]
        sheetPresentationController?.preferredCornerRadius = 32
    }
}
