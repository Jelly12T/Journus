import UIKit

final class WidgetHintViewController: UIViewController {

    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var stepStackView: UIStackView!
    @IBOutlet private weak var openTripButton: UIButton!

    private let viewModel: WidgetHintViewModel

    init(viewModel: WidgetHintViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "WidgetHintViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        titleLabel.font = AppFont.heavy(25)
        openTripButton.configuration = .capsule(title: "Vào chuyến", background: .brand, foreground: .white)
        setUpSteps()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        viewModel.didShow()
    }

    // MARK: - Actions

    @IBAction private func openTripButtonTapped() {
        viewModel.openTrip()
    }

    // MARK: - Setup

    private func setUpSteps() {
        let steps: [(text: String, bold: [String])] = [
            ("Nhấn giữ màn hình chính", []),
            ("Chạm Sửa, rồi Thêm tiện ích", ["Sửa", "Thêm tiện ích"]),
            ("Chọn Journus", ["Journus"])
        ]
        for (index, step) in steps.enumerated() {
            stepStackView.addArrangedSubview(WidgetStepView(
                number: index + 1,
                text: step.text,
                boldParts: step.bold,
                showsDivider: index < steps.count - 1
            ))
        }
    }
}
