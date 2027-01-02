import UIKit

final class HeirPickView: UIStackView {

    private let handover: AccountDeleteViewModel.Handover
    private var buttons: [UUID: UIButton] = [:]
    private let columns = 3

    init(handover: AccountDeleteViewModel.Handover, onPick: @escaping (Member) -> Void) {
        self.handover = handover
        super.init(frame: .zero)
        axis = .vertical
        spacing = 8

        let titleLabel = UILabel()
        titleLabel.text = handover.title
        titleLabel.font = AppFont.medium(15)
        titleLabel.textColor = .textSecondary
        addArrangedSubview(titleLabel)

        for start in stride(from: 0, to: handover.heirs.count, by: columns) {
            let heirs = handover.heirs[start..<min(start + columns, handover.heirs.count)]
            let row = UIStackView(arrangedSubviews: heirs.map { makeButton(for: $0, onPick: onPick) })
            row.spacing = 8
            row.distribution = .fillEqually
            addArrangedSubview(row)
        }
    }

    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func makeButton(for heir: Member, onPick: @escaping (Member) -> Void) -> UIButton {
        let button = UIButton(primaryAction: UIAction { _ in onPick(heir) })
        button.heightAnchor.constraint(equalToConstant: 50).isActive = true
        buttons[heir.id] = button
        return button
    }

    // MARK: - Content

    func showSelected(_ heirIDs: [UUID: UUID]) {
        for heir in handover.heirs {
            let isSelected = heirIDs[handover.tripID] == heir.id
            buttons[heir.id]?.configuration = .capsule(
                title: heir.displayName,
                font: AppFont.semibold(16),
                background: isSelected ? .ink : .card,
                foreground: isSelected ? .onInk : .textMuted
            )
            buttons[heir.id]?.isSelected = isSelected
        }
    }
}
