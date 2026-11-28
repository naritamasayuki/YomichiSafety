import SwiftUI
import SwiftData

/// アプリエントリーポイント
@main
struct YomichiSafetyApp: App {
    private var isRunningUnitTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    var body: some Scene {
        WindowGroup {
            if isRunningUnitTests {
                Color.clear
            } else {
                MainTabView()
            }
        }
        .modelContainer(for: [EvidenceLog.self, NearMissMemo.self, SavedRouteEvaluation.self])
    }
}
