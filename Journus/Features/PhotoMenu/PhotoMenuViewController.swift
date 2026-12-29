import UIKit

final class PhotoMenuViewController: UIViewController {

    @IBOutlet private weak var rowStackView: UIStackView!

    private let viewModel: PhotoMenuViewModel

    init(viewModel: PhotoMenuViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "PhotoMenuViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        for (index, item) in viewModel.items.enumerated() {
            if index > 0 { rowStackView.addArrangedSubview(makeLine()) }
            rowStackView.addArrangedSubview(makeRow(for: item))
        }
    }

    // MARK: - Rows

    private func makeRow(for item: PhotoMenuData.Item) -> UIButton {
        var configuration = UIButton.Configuration.text(item.title, foreground: item.isDanger ? .danger : .ink)
        configuration.attributedTitle?.font = AppFont.semibold(18)
        configuration.image = UIImage(systemName: item.symbol)
        configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 18, weight: .medium)
        configuration.imagePadding = 12
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 4)
        let button = UIButton(configuration: configuration)
        button.contentHorizontalAlignment = .leading
        button.heightAnchor.constraint(equalToConstant: 60).isActive = true
        button.addAction(UIAction { [weak self] _ in self?.viewModel.pick(item) }, for: .touchUpInside)
        return button
    }

    private func makeLine() -> UIView {
        let line = UIView()
        line.backgroundColor = .line
        line.heightAnchor.constraint(equalToConstant: 1).isActive = true
        return line
    }
}
