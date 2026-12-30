import UIKit

final class ImportGroupView: UIStackView {

    init(group: ImportPhotosViewModel.Group, loadImage: @escaping (String) async -> UIImage?, onToggle: @escaping () -> Void) {
        super.init(frame: .zero)
        axis = .vertical
        spacing = 8
        addArrangedSubview(header(for: group, onToggle: onToggle))
        addArrangedSubview(previews(of: group, loadImage: loadImage))
    }

    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Header

    private func header(for group: ImportPhotosViewModel.Group, onToggle: @escaping () -> Void) -> UIView {
        let nameLabel = UILabel()
        nameLabel.text = group.title
        nameLabel.font = AppFont.semibold(19)
        nameLabel.textColor = .ink
        let detailLabel = UILabel()
        detailLabel.text = group.detail
        detailLabel.font = AppFont.regular(15)
        detailLabel.textColor = .textSecondary
        let texts = UIStackView(arrangedSubviews: [nameLabel, detailLabel])
        texts.axis = .vertical

        let checkView = UIImageView(image: group.isOn ? UIImage(systemName: "checkmark") : nil)
        checkView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 14, weight: .bold)
        checkView.contentMode = .center
        checkView.tintColor = .onInk
        checkView.backgroundColor = group.isOn ? .ink : .clear
        checkView.layer.cornerRadius = 16
        checkView.layer.borderWidth = 2
        checkView.layer.borderColor = (group.isOn ? UIColor.ink : .textSecondary).cgColor

        let row = UIStackView(arrangedSubviews: [texts, checkView])
        row.spacing = 12
        row.alignment = .center
        row.isUserInteractionEnabled = false
        row.translatesAutoresizingMaskIntoConstraints = false
        let control = UIControl()
        control.addSubview(row)
        NSLayoutConstraint.activate([
            control.heightAnchor.constraint(equalToConstant: 56),
            row.centerYAnchor.constraint(equalTo: control.centerYAnchor),
            row.leadingAnchor.constraint(equalTo: control.leadingAnchor, constant: 20),
            row.trailingAnchor.constraint(equalTo: control.trailingAnchor, constant: -20),
            checkView.widthAnchor.constraint(equalToConstant: 32),
            checkView.heightAnchor.constraint(equalToConstant: 32)
        ])
        control.addAction(UIAction { _ in onToggle() }, for: .touchUpInside)
        control.isAccessibilityElement = true
        control.accessibilityLabel = "\(group.title), \(group.detail)"
        control.accessibilityTraits = group.isOn ? [.button, .selected] : .button
        return control
    }

    // MARK: - Previews

    private func previews(of group: ImportPhotosViewModel.Group, loadImage: @escaping (String) async -> UIImage?) -> UIView {
        let row = UIStackView()
        row.spacing = 6
        row.isLayoutMarginsRelativeArrangement = true
        row.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 0, leading: 12, bottom: 0, trailing: 12)
        row.distribution = .fillEqually
        row.alpha = group.isOn ? 1 : 0.35
        row.heightAnchor.constraint(equalToConstant: 116).isActive = true
        for id in group.previewIDs {
            let imageView = UIImageView()
            imageView.backgroundColor = .chip
            imageView.contentMode = .scaleAspectFill
            imageView.clipsToBounds = true
            imageView.layer.cornerRadius = 22
            row.addArrangedSubview(imageView)
            Task { [weak imageView] in
                let image = await loadImage(id)
                imageView?.image = image
            }
        }
        return row
    }
}
