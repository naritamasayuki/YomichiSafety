import SwiftUI

/// メインタブ構成（マップ / ルート診断 / 記録ログ / 設定）
struct MainTabView: View {
    @State private var locationService = LocationService()
    @State private var recorder = EmergencyRecorderService()
    @State private var buzzer = SafetyBuzzerService()
    @State private var storeKit = StoreKitService()
    @State private var adMob = AdMobService()
    @State private var selectedTab: Int = Int(ProcessInfo.processInfo.environment["INITIAL_TAB"] ?? "0") ?? 0

    var body: some View {
        TabView(selection: $selectedTab) {
            SafetyMapView(
                locationService: locationService,
                recorder: recorder,
                buzzer: buzzer,
                storeKit: storeKit
            )
            .tag(0)
            .tabItem {
                Label(String(localized: "tab_map"), systemImage: "map.fill")
            }

            RouteCheckView(storeKit: storeKit, adMob: adMob)
                .tag(1)
                .tabItem {
                    Label(String(localized: "tab_route"), systemImage: "figure.walk")
                }

            EvidenceLogsView(storeKit: storeKit)
                .tag(2)
                .tabItem {
                    Label(String(localized: "tab_logs"), systemImage: "waveform.circle.fill")
                }

            SettingsView(storeKit: storeKit)
                .tag(3)
                .tabItem {
                    Label(String(localized: "tab_settings"), systemImage: "gearshape.fill")
                }
        }
        .task {
            // ユニットテスト実行時やスクリーンショット撮影時はATTダイアログ表示をスキップ
            guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil,
                  ProcessInfo.processInfo.environment["SKIP_ATT"] == nil else {
                return
            }
            await adMob.configureIfNeeded(isPro: storeKit.isProPurchased)
        }
    }
}
