import Foundation

/// Amazon アソシエイト（物販アフィリエイト）用の安全なURL生成サービス
enum AffiliateService {
    /// 共通 Amazon アソシエイト トラッキング ID（日本・Amazon.co.jp）
    static let amazonJapanAssociateTag = "shirokumacamp-22"

    /// おすすめ防犯グッズの種別
    enum RecommendedItem: String, CaseIterable, Identifiable {
        case securityBuzzer
        case portableCharger
        case tacticalFlashlight

        var id: String { rawValue }

        var localizedTitle: String {
            switch self {
            case .securityBuzzer: return String(localized: "affiliate_item_buzzer")
            case .portableCharger: return String(localized: "affiliate_item_charger")
            case .tacticalFlashlight: return String(localized: "affiliate_item_flashlight")
            }
        }

        var searchKeyword: String {
            let lang = Locale.current.language.languageCode?.identifier ?? "en"
            switch (self, lang) {
            case (.securityBuzzer, "ja"): return "防犯ブザー 大音量"
            case (.portableCharger, "ja"): return "モバイルバッテリー 小型"
            case (.tacticalFlashlight, "ja"): return "懐中電灯 小型 高輝度"
            default:
                switch self {
                case .securityBuzzer: return "personal safety alarm keychain"
                case .portableCharger: return "compact portable charger power bank"
                case .tacticalFlashlight: return "compact bright led flashlight"
                }
            }
        }
    }

    /// ロケールに応じて Amazon 検索URLを URLComponents で安全に生成する
    static func amazonSearchURL(for keyword: String, locale: Locale = .current) -> URL? {
        let isJapan = locale.region?.identifier == "JP" || locale.language.languageCode?.identifier == "ja"
        var components = URLComponents()
        components.scheme = "https"
        components.host = isJapan ? "www.amazon.co.jp" : "www.amazon.com"
        components.path = "/s"

        var queryItems = [URLQueryItem(name: "k", value: keyword)]
        if isJapan {
            queryItems.append(URLQueryItem(name: "tag", value: amazonJapanAssociateTag))
        }
        components.queryItems = queryItems
        return components.url
    }
}
