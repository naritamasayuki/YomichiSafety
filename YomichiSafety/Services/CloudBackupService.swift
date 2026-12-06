import Foundation
import SwiftData
import Observation

/// iCloud Drive / CloudKit を利用した証拠ファイル自動バックアップサービス（Pro限定）
@Observable
@MainActor
final class CloudBackupService {
    static let iCloudContainerID = "iCloud.com.shirokumacamp.yomichisafety"
    static let backupEnabledKey = "icloud_auto_backup_enabled"

    var isSyncing = false
    var lastSyncDate: Date?
    var backedUpFileCount = 0
    var statusMessage: String?

    /// 端末が iCloud にサインインしているか確認
    var isICloudAvailable: Bool {
        FileManager.default.ubiquityIdentityToken != nil
    }

    /// バックアップ機能が有効化されているか（Pro購入済みかつユーザー設定ON）
    static func isBackupActive(isPro: Bool, defaults: UserDefaults = .standard) -> Bool {
        isPro && defaults.bool(forKey: backupEnabledKey)
    }

    /// 証拠ファイルを iCloud コンテナへバックアップ・復元同期する
    func syncEvidenceFiles(logs: [EvidenceLog], isPro: Bool) async {
        guard Self.isBackupActive(isPro: isPro) else { return }
        guard isICloudAvailable else {
            statusMessage = String(localized: "icloud_status_unavailable")
            return
        }

        isSyncing = true
        statusMessage = nil
        defer { isSyncing = false }

        let fileManager = FileManager.default
        let backupEntries = logs.map { ($0.fileName, $0.fileURL) }

        let resultCount = await Task.detached(priority: .utility) { () -> Int in
            guard let ubiquityRoot = fileManager.url(forUbiquityContainerIdentifier: Self.iCloudContainerID) else {
                return -1
            }
            let backupDir = ubiquityRoot
                .appendingPathComponent("Documents", isDirectory: true)
                .appendingPathComponent("EvidenceBackup", isDirectory: true)

            do {
                try fileManager.createDirectory(at: backupDir, withIntermediateDirectories: true)
            } catch {
                AppLogger.storage.error("iCloudバックアップフォルダ作成失敗: \(error.localizedDescription)")
                return -1
            }

            var synced = 0
            for (fileName, localURL) in backupEntries {
                let cloudURL = backupDir.appendingPathComponent(fileName)
                if fileManager.fileExists(atPath: localURL.path) {
                    if !fileManager.fileExists(atPath: cloudURL.path) {
                        do {
                            try fileManager.copyItem(at: localURL, to: cloudURL)
                            synced += 1
                        } catch {
                            AppLogger.storage.error("iCloudアップロード失敗(\(fileName)): \(error.localizedDescription)")
                        }
                    } else {
                        synced += 1
                    }
                } else if fileManager.fileExists(atPath: cloudURL.path) {
                    // 機種変更等でローカルにない場合は iCloud から復元
                    do {
                        try fileManager.startDownloadingUbiquitousItem(at: cloudURL)
                        try fileManager.copyItem(at: cloudURL, to: localURL)
                        synced += 1
                    } catch {
                        AppLogger.storage.warning("iCloud復元待機または失敗(\(fileName)): \(error.localizedDescription)")
                    }
                }
            }
            return synced
        }.value

        if resultCount >= 0 {
            backedUpFileCount = resultCount
            lastSyncDate = Date()
            statusMessage = String(format: String(localized: "icloud_sync_completed_format"), resultCount)
            AppLogger.storage.info("iCloudバックアップ同期完了: \(resultCount)件")
        } else {
            statusMessage = String(localized: "icloud_status_unavailable")
        }
    }
}
