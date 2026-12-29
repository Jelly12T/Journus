import Combine
import CoreLocation

protocol LocationServicing: AnyObject {
    var point: GeoPoint? { get }
    var updates: AnyPublisher<Void, Never> { get }
    func start()
    func stop()
}

// MARK: - LocationService

final class LocationService: NSObject, LocationServicing {

    private let manager = CLLocationManager()
    private let subject = PassthroughSubject<Void, Never>()
    private var location: CLLocation?
    private var isRunning = false
    // 60 giây
    private let maxAge: TimeInterval = 60

    var updates: AnyPublisher<Void, Never> { subject.eraseToAnyPublisher() }

    var point: GeoPoint? {
        guard let location,
              (0...AppDefaults.placeRadius).contains(location.horizontalAccuracy),
              -location.timestamp.timeIntervalSinceNow <= maxAge else { return nil }
        return GeoPoint(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)
    }

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    func start() {
        isRunning = true
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else {
            manager.startUpdatingLocation()
        }
    }

    func stop() {
        isRunning = false
        manager.stopUpdatingLocation()
    }
}

// MARK: - CLLocationManagerDelegate

extension LocationService: CLLocationManagerDelegate {

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard isRunning, manager.authorizationStatus != .notDetermined else { return }
        manager.startUpdatingLocation()
        subject.send()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        location = locations.last
        subject.send()
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        subject.send()
    }
}
