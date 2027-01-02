import UIKit

extension UIViewController {

    func fitSheetToContent(width: CGFloat, bottomSpacing: CGFloat = 16) {
        let height = view.systemLayoutSizeFitting(
            CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        ).height
        sheetPresentationController?.detents = [.custom { [weak self] _ in
            let safeBottom = self?.presentingViewController?.view.safeAreaInsets.bottom ?? 0
            return height - min(safeBottom, bottomSpacing)
        }]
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
