import UIKit

final class DayStripView: UIScrollView {

    var onPick: ((CalendarDay?) -> Void)?

    private let stackView = UIStackView()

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
        showsHorizontalScrollIndicator = false
        stackView.spacing = 6
        stackView.distribution = .fillEqually
        stackView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stackView)
        NSLayoutConstraint.activate([
            stackView.topAnchor.constraint(equalTo: contentLayoutGuide.topAnchor),
            stackView.bottomAnchor.constraint(equalTo: contentLayoutGuide.bottomAnchor),
            stackView.leadingAnchor.constraint(equalTo: contentLayoutGuide.leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: contentLayoutGuide.trailingAnchor),
            stackView.heightAnchor.constraint(equalTo: frameLayoutGuide.heightAnchor),
            stackView.widthAnchor.constraint(greaterThanOrEqualTo: frameLayoutGuide.widthAnchor)
        ])
    }

    // MARK: - Content

    func configure(days: [CalendarDay?], selected: CalendarDay?, background: UIColor = .clear) {
        stackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for day in days {
            stackView.addArrangedSubview(button(for: day, isSelected: day == selected, background: background))
        }
        layoutIfNeeded()
        if let index = days.firstIndex(of: selected) {
            scrollRectToVisible(stackView.arrangedSubviews[index].frame, animated: false)
        }
    }

    private func button(for day: CalendarDay?, isSelected: Bool, background: UIColor) -> UIButton {
        var title = AttributedString(day?.weekdayText ?? "Chưa", attributes: AttributeContainer([.font: AppFont.regular(13)]))
        title += AttributedString("\n")
        title += AttributedString(day.map { "\($0.day)" } ?? "xếp", attributes: AttributeContainer([.font: AppFont.semibold(20)]))

        var configuration = UIButton.Configuration.filled()
        configuration.attributedTitle = title
        configuration.titleAlignment = .center
        configuration.contentInsets = .zero
        configuration.baseBackgroundColor = isSelected ? .ink : background
        configuration.baseForegroundColor = isSelected ? .white : .textSecondary
        configuration.cornerStyle = .fixed
        configuration.background.cornerRadius = 18

        let button = UIButton(configuration: configuration)
        button.addAction(UIAction { [weak self] _ in self?.onPick?(day) }, for: .touchUpInside)
        button.widthAnchor.constraint(greaterThanOrEqualToConstant: 58).isActive = true
        button.isSelected = isSelected
        button.accessibilityLabel = day.map { "\($0.weekdayText) ngày \($0.day)" } ?? "Nơi chưa xếp ngày"
        return button
    }
}
