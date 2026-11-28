import Foundation
import AppTrackingTransparency
import GoogleMobileAds
import Observation

/// Google AdMob SDK の初期化と ATT（App Tracking Transparency）許可管理サービス
@Observable
@MainActor
final class AdMobService {
    /// Google公式の iOS テスト用バナー広告ユニットID
    nonisolated static let testBannerAdUnitID = "ca-app-pub-3940256099942544/2435281174"

    /// 本番リリース用の広告ユニットID（AdMob管理画面で発行後に差し替える）
    /// Info.plist の GADBannerAdUnitID が設定されていればそれを優先使用
    nonisolated static var activeBannerAdUnitID: String {
        #if DEBUG
        return testBannerAdUnitID
        #else
        if let customID = Bundle.main.object(forInfoDictionaryKey: "GADBannerAdUnitID") as? String,
           !customID.isEmpty,
           !customID.contains("3940256099942544") {
            return customID
        }
        return testBannerAdUnitID
        #endif
    }

    var isSDKInitialized = false
    var trackingAuthorizationStatus: ATTrackingManager.AuthorizationStatus = .notDetermined

    /// ATT 許可ダイアログを表示してから AdMob SDK を初期化する
    func configureIfNeeded(isPro: Bool) async {
        guard !isPro, !isSDKInitialized else { return }

        // 画面表示直後にダイアログが競合しないよう少し待機してから ATT リクエスト
        try? await Task.sleep(for: .seconds(0.8))

        if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
            let status = await ATTrackingManager.requestTrackingAuthorization()
            trackingAuthorizationStatus = status
            AppLogger.general.info("ATTステータス: \(status.rawValue)")
        } else {
            trackingAuthorizationStatus = ATTrackingManager.trackingAuthorizationStatus
        }

        await withCheckedContinuation { continuation in
            MobileAds.shared.start { status in
                AppLogger.general.info("Google Mobile Ads SDK 初期化完了: \(status.adapterStatusesByClassName.count) adapters")
                continuation.resume()
            }
        }
        isSDKInitialized = true
    }
}
