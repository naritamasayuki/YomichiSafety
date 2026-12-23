import Foundation
import AppTrackingTransparency
import GoogleMobileAds
import Observation
import UIKit

/// Google AdMob SDK の初期化・ATT 許可管理・インタースティシャル広告制御サービス
@Observable
@MainActor
final class AdMobService {
    /// Google公式の iOS テスト用バナー広告ユニットID
    nonisolated static let testBannerAdUnitID = "ca-app-pub-3940256099942544/2435281174"
    /// Google公式の iOS テスト用インタースティシャル広告ユニットID
    nonisolated static let testInterstitialAdUnitID = "ca-app-pub-3940256099942544/4411468910"
    /// ルート診断完了後のインタースティシャル表示間隔（3回ごとに1回）
    nonisolated static let routeInterstitialInterval = 3

    /// 本番リリース用のバナー広告ユニットID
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

    /// 本番リリース用のインタースティシャル広告ユニットID
    /// Info.plist の GADInterstitialAdUnitID が設定されていればそれを優先使用
    nonisolated static var activeInterstitialAdUnitID: String {
        #if DEBUG
        return testInterstitialAdUnitID
        #else
        if let customID = Bundle.main.object(forInfoDictionaryKey: "GADInterstitialAdUnitID") as? String,
           !customID.isEmpty,
           !customID.contains("3940256099942544") {
            return customID
        }
        return testInterstitialAdUnitID
        #endif
    }

    var isSDKInitialized = false
    var trackingAuthorizationStatus: ATTrackingManager.AuthorizationStatus = .notDetermined

    private var interstitialAd: InterstitialAd?
    private var isLoadingInterstitial = false
    private let fullScreenCoordinator = FullScreenAdCoordinator()

    /// ルート診断完了時にインタースティシャルを表示すべきか判定する純粋関数
    nonisolated static func shouldShowRouteInterstitial(isPro: Bool, completedCount: Int) -> Bool {
        guard !isPro, completedCount > 0 else { return false }
        return completedCount % routeInterstitialInterval == 0
    }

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
        await loadInterstitialIfNeeded(isPro: isPro)
    }

    /// インタースティシャル広告を事前ロードする（Proユーザー・テスト時はスキップ）
    func loadInterstitialIfNeeded(isPro: Bool) async {
        guard !isPro,
              ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil,
              interstitialAd == nil,
              !isLoadingInterstitial else {
            return
        }

        isLoadingInterstitial = true
        defer { isLoadingInterstitial = false }

        do {
            let ad = try await InterstitialAd.load(with: Self.activeInterstitialAdUnitID, request: Request())
            interstitialAd = ad
            AppLogger.general.debug("AdMob インタースティシャル広告プリロード成功")
        } catch {
            AppLogger.general.warning("AdMob インタースティシャル広告プリロード失敗: \(error.localizedDescription)")
        }
    }

    /// 条件を満たす場合にルート診断完了後のインタースティシャルを表示し、閉じた後に onDismiss を実行する
    /// - Note: 防犯ブザー・ダミー通話・緊急録音など緊急機能の前後には絶対に呼び出さないこと。
    func presentRouteInterstitialIfEligible(
        isPro: Bool,
        completedCount: Int,
        onDismiss: @escaping @MainActor () -> Void
    ) {
        guard Self.shouldShowRouteInterstitial(isPro: isPro, completedCount: completedCount),
              let ad = interstitialAd,
              let rootVC = Self.topViewController() else {
            Task { await loadInterstitialIfNeeded(isPro: isPro) }
            onDismiss()
            return
        }

        fullScreenCoordinator.onDismiss = { [weak self] in
            Task { @MainActor [weak self] in
                self?.interstitialAd = nil
                await self?.loadInterstitialIfNeeded(isPro: isPro)
                onDismiss()
            }
        }
        ad.fullScreenContentDelegate = fullScreenCoordinator
        interstitialAd = nil
        ad.present(from: rootVC)
    }

    private static func topViewController() -> UIViewController? {
        guard let root = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .flatMap({ $0.windows })
            .first(where: { $0.isKeyWindow })?
            .rootViewController else {
            return nil
        }
        var current = root
        while let presented = current.presentedViewController {
            current = presented
        }
        return current
    }
}

private final class FullScreenAdCoordinator: NSObject, FullScreenContentDelegate {
    var onDismiss: (() -> Void)?

    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        let handler = onDismiss
        onDismiss = nil
        handler?()
    }

    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        AppLogger.general.warning("AdMob インタースティシャル表示失敗: \(error.localizedDescription)")
        let handler = onDismiss
        onDismiss = nil
        handler?()
    }
}
