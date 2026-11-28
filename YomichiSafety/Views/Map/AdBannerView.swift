import SwiftUI
import GoogleMobileAds

/// Google AdMob バナー広告（SwiftUI ラッパー）
struct AdBannerView: View {
    let adUnitID: String

    init(adUnitID: String = AdMobService.activeBannerAdUnitID) {
        self.adUnitID = adUnitID
    }

    var body: some View {
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil {
            BannerViewRepresentable(adUnitID: adUnitID)
                .frame(height: 50)
                .frame(maxWidth: .infinity)
                .background(.thinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }
}

private struct BannerViewRepresentable: UIViewRepresentable {
    let adUnitID: String

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = adUnitID
        banner.delegate = context.coordinator
        banner.rootViewController = Self.rootViewController()
        banner.load(Request())
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {
        if uiView.rootViewController == nil {
            uiView.rootViewController = Self.rootViewController()
        }
    }

    private static func rootViewController() -> UIViewController? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }?
            .rootViewController
    }

    final class Coordinator: NSObject, BannerViewDelegate {
        func bannerViewDidReceiveAd(_ bannerView: BannerView) {
            AppLogger.general.debug("AdMob バナー広告読み込み成功")
        }

        func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
            AppLogger.general.warning("AdMob バナー広告読み込み失敗: \(error.localizedDescription)")
        }
    }
}
