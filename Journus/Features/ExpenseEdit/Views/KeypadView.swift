import UIKit

final class KeypadView: UIStackView {

    var onKey: ((String) -> Void)?
    var onDelete: (() -> Void)?

    required init(coder: NSCoder) {
        super.init(coder: coder)
        axis = .vertical
        spacing = 6
        distribution = .fillEqually
        for keys in [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["000", "0", nil]] {
            let row = UIStackView(arrangedSubviews: keys.map(makeKey))
            row.spacing = 6
            row.distribution = .fillEqually
            addArrangedSubview(row)
        }
    }

    private func makeKey(_ key: String?) -> UIButton {
        var configuration = UIButton.Configuration.text(key ?? "", font: AppFont.medium(29))
        configuration.background.backgroundColor = .key
        configuration.background.cornerRadius = 24
        configuration.contentInsets = .zero
        if key == nil {
            configuration.image = UIImage(systemName: "chevron.left")
            configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 22, weight: .medium)
        }
        let button = UIButton(configuration: configuration)
        button.accessibilityLabel = key ?? "Xoá một số"
        button.addAction(UIAction { [weak self] _ in
            if let key { self?.onKey?(key) } else { self?.onDelete?() }
        }, for: .touchUpInside)
        return button
    }
}
