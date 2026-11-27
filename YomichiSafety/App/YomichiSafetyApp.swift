import SwiftUI
import SwiftData

/// アプリエントリーポイント
@main
struct YomichiSafetyApp: App {
    var body: some Scene {
        WindowGroup {
            MainTabView()
        }
        .modelContainer(for: [EvidenceLog.self, NearMissMemo.self, SavedRouteEvaluation.self])
    }
}
