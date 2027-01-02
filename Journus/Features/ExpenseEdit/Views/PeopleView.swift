import UIKit

final class PeopleView: UIStackView {

    var onPick: ((UUID) -> Void)?

    private let font = AppFont.semibold(16)
    private let gap: CGFloat = 6
    private let sidePadding: CGFloat = 8
    private var people: [ExpenseEditViewModel.Person] = []
    private var columns = 0

    required init(coder: NSCoder) {
        super.init(coder: coder)
        axis = .vertical
        spacing = gap
    }

    // MARK: - Layout

    override func layoutSubviews() {
        if fittingColumns() != columns { showPeople() }
        super.layoutSubviews()
    }

    private func fittingColumns() -> Int {
        let width = (bounds.width - gap * 3) / 4 - sidePadding * 2
        let longest = people.map { ($0.name as NSString).size(withAttributes: [.font: font]).width.rounded(.up) }.max() ?? 0
        return longest > width ? 2 : 4
    }

    // MARK: - Content

    func configure(with people: [ExpenseEditViewModel.Person]) {
        self.people = people
        showPeople()
    }

    private func showPeople() {
        columns = fittingColumns()
        arrangedSubviews.forEach { $0.removeFromSuperview() }
        for start in stride(from: 0, to: people.count, by: columns) {
            var views: [UIView] = people[start..<min(start + columns, people.count)].map(makeButton)
            if start > 0 {
                while views.count < columns { views.append(UIView()) }
            }
            let row = UIStackView(arrangedSubviews: views)
            row.spacing = gap
            row.distribution = .fillEqually
            addArrangedSubview(row)
        }
    }

    private func makeButton(for person: ExpenseEditViewModel.Person) -> UIButton {
        var configuration = UIButton.Configuration.capsule(
            title: person.name,
            font: font,
            background: person.isOn ? .ink : .card,
            foreground: person.isOn ? .onInk : .textMuted
        )
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: sidePadding, bottom: 0, trailing: sidePadding)
        let button = UIButton(configuration: configuration)
        button.isSelected = person.isOn
        button.heightAnchor.constraint(equalToConstant: 48).isActive = true
        button.addAction(UIAction { [weak self] _ in self?.onPick?(person.id) }, for: .touchUpInside)
        return button
    }
}
