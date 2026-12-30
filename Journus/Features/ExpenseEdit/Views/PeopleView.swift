import UIKit

final class PeopleView: UIStackView {

    var onPick: ((UUID) -> Void)?

    // Dài hơn thì không vừa ô khi xếp 4 cột
    private let shortNameLength = 9

    required init(coder: NSCoder) {
        super.init(coder: coder)
        axis = .vertical
        spacing = 8
    }

    func configure(with people: [ExpenseEditViewModel.Person]) {
        arrangedSubviews.forEach { $0.removeFromSuperview() }
        let columns = people.contains { $0.name.count > shortNameLength } ? 2 : 4
        for start in stride(from: 0, to: people.count, by: columns) {
            var views: [UIView] = people[start..<min(start + columns, people.count)].map(makeButton)
            if start > 0 {
                while views.count < columns { views.append(UIView()) }
            }
            let row = UIStackView(arrangedSubviews: views)
            row.spacing = 8
            row.distribution = .fillEqually
            addArrangedSubview(row)
        }
    }

    private func makeButton(for person: ExpenseEditViewModel.Person) -> UIButton {
        var configuration = UIButton.Configuration.capsule(
            title: person.name,
            font: AppFont.semibold(16),
            background: person.isOn ? .ink : .card,
            foreground: person.isOn ? .onInk : .textMuted
        )
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 8)
        let button = UIButton(configuration: configuration)
        button.isSelected = person.isOn
        button.heightAnchor.constraint(equalToConstant: 48).isActive = true
        button.addAction(UIAction { [weak self] _ in self?.onPick?(person.id) }, for: .touchUpInside)
        return button
    }
}
