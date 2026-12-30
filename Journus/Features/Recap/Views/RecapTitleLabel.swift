import UIKit

// Tên chuyến hiện dần từ trái sang phải như đang viết
final class RecapTitleLabel: UILabel {

    var written: CGFloat = 1 {
        didSet { layOutMask() }
    }

    private let maskLayer = CALayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUp()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUp()
    }

    // MARK: - Setup

    private func setUp() {
        textColor = .ink
        textAlignment = .center
        adjustsFontSizeToFitWidth = true
        minimumScaleFactor = 0.5
        maskLayer.backgroundColor = UIColor.black.cgColor
        layer.mask = maskLayer
    }

    // MARK: - Layout

    override func layoutSubviews() {
        super.layoutSubviews()
        layOutMask()
    }

    private func layOutMask() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        maskLayer.frame = bounds.insetBy(dx: 0, dy: -10)
        maskLayer.frame.size.width *= written
        CATransaction.commit()
    }
}
