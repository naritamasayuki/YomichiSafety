import Foundation
import SwiftData

/// 自分のヒヤリハットメモ（非公開・ローカル完結）
@Model
final class NearMissMemo {
    var id: UUID = UUID()
    var createdAt: Date = Date()
    var title: String = ""
    var detail: String = ""
    var categoryRawValue: String = NearMissCategory.darkStreet.rawValue
    var latitude: Double = 0.0
    var longitude: Double = 0.0
    var address: String = ""

    init(
        id: UUID = UUID(),
        createdAt: Date = Date(),
        title: String,
        detail: String = "",
        category: NearMissCategory = .darkStreet,
        latitude: Double,
        longitude: Double,
        address: String = ""
    ) {
        self.id = id
        self.createdAt = createdAt
        self.title = title
        self.detail = detail
        self.categoryRawValue = category.rawValue
        self.latitude = latitude
        self.longitude = longitude
        self.address = address
    }

    var category: NearMissCategory {
        get { NearMissCategory(rawValue: categoryRawValue) ?? .other }
        set { categoryRawValue = newValue.rawValue }
    }
}

/// ヒヤリハットメモの分類
enum NearMissCategory: String, CaseIterable, Identifiable {
    case darkStreet = "dark_street"
    case lowVisibility = "low_visibility"
    case suspicious = "suspicious"
    case safeSpot = "safe_spot"
    case other = "other"

    var id: String { rawValue }

    /// 多言語対応ラベル
    var localizedTitle: String {
        switch self {
        case .darkStreet:
            return String(localized: "category_dark_street")
        case .lowVisibility:
            return String(localized: "category_low_visibility")
        case .suspicious:
            return String(localized: "category_suspicious")
        case .safeSpot:
            return String(localized: "category_safe_spot")
        case .other:
            return String(localized: "category_other")
        }
    }

    var systemImageName: String {
        switch self {
        case .darkStreet: return "lightbulb.slash.fill"
        case .lowVisibility: return "eye.slash.fill"
        case .suspicious: return "exclamationmark.triangle.fill"
        case .safeSpot: return "checkmark.shield.fill"
        case .other: return "mappin.circle.fill"
        }
    }
}
