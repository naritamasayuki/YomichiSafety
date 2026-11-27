import Foundation
import MapKit
import SwiftUI

/// 駆け込みスポットの種類
enum SafetySpotCategory: String, CaseIterable, Identifiable {
    case convenienceStore
    case police
    case hospital
    case open24Hours

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .convenienceStore:
            return String(localized: "spot_convenience_store")
        case .police:
            return String(localized: "spot_police")
        case .hospital:
            return String(localized: "spot_hospital")
        case .open24Hours:
            return String(localized: "spot_open_24h")
        }
    }

    /// 言語環境に応じた MKLocalSearch 用クエリキーワード
    var searchQuery: String {
        let lang = Locale.current.language.languageCode?.identifier ?? "en"
        switch (self, lang) {
        case (.convenienceStore, "ja"): return "コンビニ"
        case (.police, "ja"): return "交番 警察署"
        case (.hospital, "ja"): return "病院 救急"
        case (.open24Hours, "ja"): return "24時間営業"
        case (.convenienceStore, "zh"): return "便利店"
        case (.police, "zh"): return "派出所 警察局"
        case (.hospital, "zh"): return "医院 急诊"
        case (.open24Hours, "zh"): return "24小时"
        case (.convenienceStore, _): return "convenience store"
        case (.police, _): return "police station"
        case (.hospital, _): return "hospital"
        case (.open24Hours, _): return "24 hour store"
        }
    }

    var systemImageName: String {
        switch self {
        case .convenienceStore: return "storefront.fill"
        case .police: return "shield.lefthalf.filled"
        case .hospital: return "cross.case.fill"
        case .open24Hours: return "clock.fill"
        }
    }

    var tintColor: Color {
        switch self {
        case .convenienceStore: return .green
        case .police: return .blue
        case .hospital: return .red
        case .open24Hours: return .orange
        }
    }
}

/// 地図上に表示する駆け込みスポット
struct SafetySpot: Identifiable, Hashable {
    let id: String
    let name: String
    let category: SafetySpotCategory
    let coordinate: CLLocationCoordinate2D
    let address: String
    let phoneNumber: String?

    init(mapItem: MKMapItem, category: SafetySpotCategory) {
        let coord = mapItem.placemark.coordinate
        let title = mapItem.name ?? category.localizedTitle
        self.id = "\(category.rawValue)_\(title)_\(String(format: "%.5f", coord.latitude))_\(String(format: "%.5f", coord.longitude))"
        self.name = title
        self.category = category
        self.coordinate = coord
        self.address = [
            mapItem.placemark.administrativeArea,
            mapItem.placemark.locality,
            mapItem.placemark.thoroughfare,
            mapItem.placemark.subThoroughfare
        ].compactMap { $0 }.joined(separator: " ")
        self.phoneNumber = mapItem.phoneNumber
    }

    static func == (lhs: SafetySpot, rhs: SafetySpot) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
