import Foundation
import AppKit
import CoreLocation

@MainActor
final class LocationProvider: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = LocationProvider()

    @Published private(set) var coordinate: CLLocationCoordinate2D?
    @Published private(set) var placeName: String?
    @Published private(set) var status: CLAuthorizationStatus = .notDetermined
    @Published private(set) var message: String?

    private let manager = CLLocationManager()
    private var lastRequest = Date.distantPast
    private var lastGeocode = Date.distantPast

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyThreeKilometers
        status = manager.authorizationStatus
    }

    var isAuthorized: Bool {
        status == .authorized || status == .authorizedAlways
    }

    func request() {
        status = manager.authorizationStatus
        switch status {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorized, .authorizedAlways:
            guard Date().timeIntervalSince(lastRequest) > 15 else { return }
            lastRequest = Date()
            manager.requestLocation()
        case .denied, .restricted:
            message = "Location access is off"
        @unknown default:
            break
        }
    }

    func openPrivacySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_LocationServices") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: CLLocationManagerDelegate

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let newStatus = manager.authorizationStatus
        Task { @MainActor in
            self.status = newStatus
            if self.isAuthorized {
                self.request()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let last = locations.last else { return }
        let latitude = last.coordinate.latitude
        let longitude = last.coordinate.longitude
        Task { @MainActor in
            self.coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
            self.message = nil
            self.reverseGeocode(CLLocation(latitude: latitude, longitude: longitude))
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            if self.coordinate == nil {
                self.message = "Could not find your location"
            }
        }
    }

    private func reverseGeocode(_ location: CLLocation) {
        guard Date().timeIntervalSince(lastGeocode) > 60 else { return }
        lastGeocode = Date()
        CLGeocoder().reverseGeocodeLocation(location) { [weak self] placemarks, _ in
            guard let place = placemarks?.first else { return }
            let name = place.locality ?? place.subAdministrativeArea ?? place.administrativeArea ?? "My location"
            Task { @MainActor in
                self?.placeName = name
            }
        }
    }
}
