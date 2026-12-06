import SwiftUI
import SwiftData

/// アプリエントリーポイント
@main
struct YomichiSafetyApp: App {
    private var isRunningUnitTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    private let sharedModelContainer: ModelContainer = {
        let schema = Schema([EvidenceLog.self, NearMissMemo.self, SavedRouteEvaluation.self])
        // iCloud利用可能時はCloudKit同期を試行し、未サインインやテスト環境ではローカルへ安全にフォールバック
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil,
           FileManager.default.ubiquityIdentityToken != nil {
            let cloudConfig = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: false,
                cloudKitDatabase: .automatic
            )
            if let container = try? ModelContainer(for: schema, configurations: [cloudConfig]) {
                return container
            }
            AppLogger.storage.warning("CloudKit ModelContainer初期化にフォールバックします")
        }

        let localConfig = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .none
        )
        do {
            return try ModelContainer(for: schema, configurations: [localConfig])
        } catch {
            fatalError("SwiftData ModelContainer の初期化に失敗しました: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            if isRunningUnitTests {
                Color.clear
            } else {
                MainTabView()
            }
        }
        .modelContainer(sharedModelContainer)
    }
}
