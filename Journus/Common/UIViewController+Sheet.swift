import UIKit

extension UIViewController {

    func fitSheetToContent(width: CGFloat) {
        let height = view.systemLayoutSizeFitting(
            CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        ).height
        sheetPresentationController?.detents = [.custom { _ in height }]
        applySheetStyle()
    }

    func applySheetStyle() {
        sheetPresentationController?.preferredCornerRadius = 40
        view.backgroundColor = .clear
        let backdrop = UIVisualEffectView(effect: UIBlurEffect(style: .systemThinMaterialDark))
        backdrop.contentView.backgroundColor = .sheet
        backdrop.frame = view.bounds
        backdrop.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.insertSubview(backdrop, at: 0)
    }
}
