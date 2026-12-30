import UIKit

// Số km và số ảnh đang chạy ở trên thanh thời gian
final class RecapNumbersView: UIView {

    private let aboutLabel = UILabel()
    private let distanceLabel = UILabel()
    private let kilometerLabel = UILabel()
    private let countLabel = UILabel()
    private let photoLabel = UILabel()
    private let gap: CGFloat = 5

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
        aboutLabel.text = "khoảng"
        kilometerLabel.text = "km"
        photoLabel.text = "ảnh"
        [aboutLabel, kilometerLabel, photoLabel].forEach { $0.font = AppFont.medium(16) }
        distanceLabel.font = .monospacedDigitSystemFont(ofSize: 38, weight: .bold)
        countLabel.font = .monospacedDigitSystemFont(ofSize: 24, weight: .bold)
        [aboutLabel, distanceLabel, kilometerLabel, countLabel, photoLabel].forEach {
            $0.textColor = .ink
            addSubview($0)
        }
    }

    // MARK: - Content

    // Không có đường đi thì chỉ hiện số ảnh
    func show(kilometers: String?, photoCount: Int) {
        [aboutLabel, distanceLabel, kilometerLabel].forEach { $0.isHidden = kilometers == nil }
        distanceLabel.text = kilometers ?? "0"
        countLabel.text = "\(photoCount)"
        setNeedsLayout()
    }

    // MARK: - Layout

    // Tự xếp vì lúc xuất video view không nằm trên màn, Auto Layout không giãn theo chữ
    override func layoutSubviews() {
        super.layoutSubviews()
        let baseline = distanceLabel.font.ascender
        var x: CGFloat = 0
        for label in [aboutLabel, distanceLabel, kilometerLabel] {
            place(label, x: x, baseline: baseline)
            x = label.frame.maxX + gap
        }
        let photoWidth = photoLabel.intrinsicContentSize.width
        place(photoLabel, x: bounds.width - photoWidth, baseline: baseline)
        place(countLabel, x: photoLabel.frame.minX - gap - countLabel.intrinsicContentSize.width, baseline: baseline)
    }

    private func place(_ label: UILabel, x: CGFloat, baseline: CGFloat) {
        label.frame = CGRect(origin: CGPoint(x: x, y: baseline - label.font.ascender), size: label.intrinsicContentSize)
    }
}
