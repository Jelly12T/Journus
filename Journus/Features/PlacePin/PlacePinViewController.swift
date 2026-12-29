import Combine
import MapKit
import UIKit

final class PlacePinViewController: UIViewController {

    @IBOutlet private weak var mapView: MKMapView!
    @IBOutlet private weak var closeButton: UIButton!
    @IBOutlet private weak var cardView: UIView!
    @IBOutlet private weak var nameField: UITextField!
    @IBOutlet private weak var errorLabel: UILabel!
    @IBOutlet private weak var addButton: UIButton!
    @IBOutlet private weak var addBottomConstraint: NSLayoutConstraint!

    private let viewModel: PlacePinViewModel
    // Giữa Việt Nam, đơn vị mét
    private let defaultCenter = GeoPoint(latitude: 16.05, longitude: 108.2)
    private let countrySpan: CLLocationDistance = 1_500_000
    private let placeSpan: CLLocationDistance = 3_000
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: PlacePinViewModel) {
        self.viewModel = viewModel
        super.init(nibName: "PlacePinViewController", bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpMap()
        setUpViews()
        bindViewModel()
    }

    // MARK: - Actions

    @IBAction private func closeButtonTapped() {
        viewModel.close()
    }

    @IBAction private func nameChanged() {
        viewModel.name = nameField.text ?? ""
    }

    @IBAction private func addButtonTapped() {
        view.endEditing(true)
        viewModel.add(at: pinnedPoint)
    }

    // MARK: - Setup

    private func setUpMap() {
        mapView.delegate = self
        let center = (viewModel.center ?? defaultCenter).coordinate
        let span = viewModel.center == nil ? countrySpan : placeSpan
        mapView.setRegion(
            MKCoordinateRegion(center: center, latitudinalMeters: span, longitudinalMeters: span),
            animated: false
        )
    }

    private func setUpViews() {
        closeButton.configuration = .circle(symbol: "xmark", background: .white)
        closeButton.accessibilityLabel = "Đóng"
        cardView.layer.cornerRadius = 32
        cardView.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        nameField.font = AppFont.semibold(19)
        nameField.backgroundColor = .background
        nameField.layer.cornerRadius = 20
        nameField.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 18, height: 1))
        nameField.leftViewMode = .always
        nameField.delegate = self
        nameField.accessibilityLabel = "Tên nơi"
        errorLabel.font = AppFont.semibold(16)
        addButton.configuration = .capsule(title: "Thêm nơi này")
    }

    // MARK: - Pin

    private var pinnedPoint: GeoPoint {
        let center = CGPoint(x: mapView.bounds.midX, y: mapView.bounds.midY)
        let coordinate = mapView.convert(center, toCoordinateFrom: mapView)
        return GeoPoint(latitude: coordinate.latitude, longitude: coordinate.longitude)
    }

    // MARK: - Keyboard

    private func avoidKeyboard(_ notification: Notification) {
        guard let info = notification.userInfo,
              let screenFrame = info[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        let overlap = view.bounds.maxY - view.safeAreaInsets.bottom - view.convert(screenFrame, from: nil).minY
        addBottomConstraint.constant = max(10, overlap + 12)
        let duration = info[UIResponder.keyboardAnimationDurationUserInfoKey] as? TimeInterval ?? 0
        UIView.animate(withDuration: duration) { self.view.layoutIfNeeded() }
    }

    // MARK: - Binding

    private func bindViewModel() {
        NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)
            .sink { [weak self] in self?.avoidKeyboard($0) }
            .store(in: &cancellables)

        viewModel.$suggestedName
            .sink { [weak self] in self?.nameField.placeholder = $0 ?? "Tên nơi" }
            .store(in: &cancellables)

        viewModel.$errorMessage
            .sink { [weak self] in self?.errorLabel.text = $0 }
            .store(in: &cancellables)
    }
}

// MARK: - MKMapViewDelegate

extension PlacePinViewController: MKMapViewDelegate {
    func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
        viewModel.move(to: pinnedPoint)
    }
}

// MARK: - UITextFieldDelegate

extension PlacePinViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
    }
}
