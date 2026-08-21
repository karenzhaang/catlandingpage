import CoreLocation
import Foundation

/// Location is asked for once, only when somebody opens the Nearby tab, and it
/// is never sent off the device. MapKit searches run against Apple's service
/// with a coordinate and nothing else.
@MainActor
final class LocationProvider: NSObject, ObservableObject {
    @Published private(set) var authorization: CLAuthorizationStatus
    @Published private(set) var location: CLLocation?
    @Published private(set) var failed = false

    private let manager = CLLocationManager()
    private var continuations: [CheckedContinuation<CLLocation?, Never>] = []

    override init() {
        authorization = .notDetermined
        super.init()
        authorization = manager.authorizationStatus
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    var isDenied: Bool {
        authorization == .denied || authorization == .restricted
    }

    func requestPermission() {
        guard authorization == .notDetermined else { return }
        manager.requestWhenInUseAuthorization()
    }

    /// Returns the current location, or nil if it is not available. Never throws,
    /// because a denied permission is a normal state and not an error.
    func currentLocation() async -> CLLocation? {
        if let location, location.timestamp.timeIntervalSinceNow > -300 { return location }
        guard !isDenied else { return nil }
        if authorization == .notDetermined { manager.requestWhenInUseAuthorization() }
        manager.requestLocation()
        return await withCheckedContinuation { continuation in
            continuations.append(continuation)
        }
    }

    private func resume(with location: CLLocation?) {
        let pending = continuations
        continuations.removeAll()
        for continuation in pending { continuation.resume(returning: location) }
    }
}

extension LocationProvider: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.authorization = status
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                manager.requestLocation()
            } else if status == .denied || status == .restricted {
                self.resume(with: nil)
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let last = locations.last
        Task { @MainActor in
            self.location = last
            self.failed = false
            self.resume(with: last)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.failed = true
            self.resume(with: nil)
        }
    }
}
