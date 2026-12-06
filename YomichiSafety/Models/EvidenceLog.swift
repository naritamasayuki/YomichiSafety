import Foundation
import SwiftData

/// 緊急録音・録画の証拠保全ログ（SwiftDataモデル）
@Model
final class EvidenceLog {
    var id: UUID = UUID()
    var createdAt: Date = Date()
    var mediaType: String = "audio" // "audio" または "video"
    var fileName: String = ""       // Documentsフォルダ内のファイル名（例: "rec_xxxx.m4a"）
    var durationSeconds: Int = 0    // 録音・録画時間（秒）
    var latitude: Double = 0.0
    var longitude: Double = 0.0
    var address: String = ""        // 逆ジオコーディングで取得した住所
    var note: String = ""           // ユーザー追記用メモ

    init(
        id: UUID = UUID(),
        createdAt: Date = Date(),
        mediaType: String = "audio",
        fileName: String,
        durationSeconds: Int = 0,
        latitude: Double,
        longitude: Double,
        address: String = "",
        note: String = ""
    ) {
        self.id = id
        self.createdAt = createdAt
        self.mediaType = mediaType
        self.fileName = fileName
        self.durationSeconds = durationSeconds
        self.latitude = latitude
        self.longitude = longitude
        self.address = address
        self.note = note
    }

    /// 端末内の保存先URLを取得
    var fileURL: URL {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documents.appendingPathComponent(fileName)
    }

    /// 音声ファイルが実在するか確認
    var fileExists: Bool {
        FileManager.default.fileExists(atPath: fileURL.path)
    }
}
