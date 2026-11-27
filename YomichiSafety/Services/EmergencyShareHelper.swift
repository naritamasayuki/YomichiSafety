import Foundation
import CoreLocation

/// 緊急時の現在地共有メッセージおよびSMS/LINE URL生成ヘルパー
enum EmergencyShareHelper {
    /// 現在地共有用のテキストを生成
    static func shareMessage(coordinate: CLLocationCoordinate2D?, address: String) -> String {
        let baseText = String(localized: "emergency_share_body")
        guard let coordinate else {
            return baseText
        }
        let mapURL = "https://maps.apple.com/?ll=\(coordinate.latitude),\(coordinate.longitude)&q=CurrentLocation"
        let addressLine = address.isEmpty ? "" : "\n\(address)"
        return "\(baseText)\(addressLine)\n\(mapURL)"
    }

    /// SMS起動用URLを生成
    static func smsURL(phoneNumber: String, message: String) -> URL? {
        let cleaned = phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return nil }
        var components = URLComponents()
        components.scheme = "sms"
        components.path = cleaned
        components.queryItems = [URLQueryItem(name: "body", value: message)]
        return components.url
    }
}
