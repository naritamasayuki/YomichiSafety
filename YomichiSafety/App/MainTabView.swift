import SwiftUI

/// メインタブ構成（マップ / ルート診断 / 記録ログ / 設定）
struct MainTabView: View {
    @State private var locationService = LocationService()
    @State private var recorder = EmergencyRecorderService()
    @State private var buzzer = SafetyBuzzerService()
    @State private var storeKit = StoreKitService()

    var body: some View {
        TabView {
            SafetyMapView(
                locationService: locationService,
                recorder: recorder,
                buzzer: buzzer,
                storeKit: storeKit
            )
            .tabItem {
                Label(String(localized: "tab_map"), systemImage: "map.fill")
            }

            RouteCheckView(storeKit: storeKit)
                .tabItem {
                    Label(String(localized: "tab_route"), systemImage: "figure.walk")
                }

            EvidenceLogsView(storeKit: storeKit)
                .tabItem {
                    Label(String(localized: "tab_logs"), systemImage: "waveform.circle.fill")
                }

            SettingsView(storeKit: storeKit)
                .tabItem {
                    Label(String(localized: "tab_settings"), systemImage: "gearshape.fill")
                }
        }
    }
}
