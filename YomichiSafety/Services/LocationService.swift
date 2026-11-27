import Foundation
import CoreLocation
import Observation

/// 現在地取得と逆ジオコーディングを管理するサービス
@Observable
@MainActor
final class LocationService: NSObject, CLLocationManagerDelegate {
    var currentLocation: CLLocation?
    var currentAddress: String = ""
    var authorizationStatus: CLAuthorizationStatus = .notDetermined
    var lastErrorMessage: String?

    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var lastGeocodedLocation: CLLocation?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 15
        authorizationStatus = manager.authorizationStatus
    }

    /// 位置情報の利用許可をリクエストして測位を開始する
    func requestPermissionAndStart() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.startUpdatingLocation()
        case .denied, .restricted:
            lastErrorMessage = String(localized: "error_location_denied")
            AppLogger.location.warning("位置情報の利用が拒否されています")
        @unknown default:
            break
        }
    }

    /// 1回限りの位置情報更新を要求
    func refreshLocation() {
        if manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways {
            manager.requestLocation()
        } else {
            requestPermissionAndStart()
        }
    }

    /// 指定座標の住所を逆ジオコーディングで取得する
    func reverseGeocode(coordinate: CLLocationCoordinate2D) async -> String {
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        do {
            let placemarks = try await geocoder.reverseGeocodeLocation(location)
            guard let placemark = placemarks.first else {
                return formatCoordinates(coordinate)
            }
            let formatted = formatPlacemark(placemark)
            return formatted.isEmpty ? formatCoordinates(coordinate) : formatted
        } catch {
            AppLogger.location.error("逆ジオコーディング失敗: \(error.localizedDescription)")
            return formatCoordinates(coordinate)
        }
    }

    private func formatPlacemark(_ placemark: CLPlacemark) -> String {
        let components = [
            placemark.administrativeArea,
            placemark.locality,
            placemark.subLocality,
            placemark.thoroughfare,
            placemark.subThoroughfare
        ].compactMap { $0 }
        return components.joined(separator: "")
    }

    private func formatCoordinates(_ coordinate: CLLocationCoordinate2D) -> String {
        String(format: "%.5f, %.5f", coordinate.latitude, coordinate.longitude)
    }

    // MARK: - CLLocationManagerDelegate

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.authorizationStatus = status
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                self.lastErrorMessage = nil
                manager.startUpdatingLocation()
            } else if status == .denied || status == .restricted {
                self.lastErrorMessage = String(localized: "error_location_denied")
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last else { return }
        Task { @MainActor in
            self.currentLocation = latest
            // 50m以上移動した場合のみ逆ジオコーディングを実行してAPI負荷を抑制
            if let lastGeo = self.lastGeocodedLocation, latest.distance(from: lastGeo) < 50 {
                return
            }
            self.lastGeocodedLocation = latest
            self.currentAddress = await self.reverseGeocode(coordinate: latest.coordinate)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        AppLogger.location.error("位置情報取得エラー: \(error.localizedDescription)")
        Task { @MainActor in
            self.lastErrorMessage = String(localized: "error_location_failed")
        }
    }
}
