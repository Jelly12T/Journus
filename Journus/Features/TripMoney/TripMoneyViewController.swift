import UIKit

final class TripMoneyViewController: UIViewController {

    @IBOutlet private weak var captionLabel: UILabel!
    @IBOutlet private weak var totalLabel: UILabel!
    @IBOutlet private weak var hintLabel: UILabel!

    private let viewModel: TripMoneyViewModel

    init(viewModel: TripMoneyViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "TripMoneyViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        captionLabel.font = AppFont.regular(17)
        totalLabel.setTitle("0 đ", font: AppFont.mono(76), tracking: -0.07)
        hintLabel.font = AppFont.regular(17)
    }
}
