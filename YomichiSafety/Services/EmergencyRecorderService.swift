import Foundation
import AVFoundation
import CoreLocation
import SwiftData
import Observation

/// 緊急録音（バックグラウンド対応・日時/GPS紐づけ）を管理するサービス
@Observable
@MainActor
final class EmergencyRecorderService: NSObject, AVAudioRecorderDelegate {
    static let freeMaxDurationSeconds = 60
    static let freeMaxSavedCount = 3

    var isRecording = false
    var elapsedSeconds = 0
    var permissionDenied = false
    var errorMessage: String?

    private var recorder: AVAudioRecorder?
    private var timer: Timer?
    private var currentFileName: String?
    private var currentCoordinate: CLLocationCoordinate2D?
    private var currentAddress: String = ""
    private var isProUser = false
    private var onAutoFinish: ((EvidenceLog?) -> Void)?

    /// マイク権限を確認し、必要なら許可を求める
    func ensurePermission() async -> Bool {
        let status = AVAudioApplication.shared.recordPermission
        switch status {
        case .granted:
            permissionDenied = false
            return true
        case .undetermined:
            let granted = await AVAudioApplication.requestRecordPermission()
            permissionDenied = !granted
            return granted
        case .denied:
            permissionDenied = true
            errorMessage = String(localized: "error_mic_denied")
            return false
        @unknown default:
            return false
        }
    }

    /// 緊急録音を開始する（開始前にブザー停止等の排他制御を行うこと）
    func startRecording(
        coordinate: CLLocationCoordinate2D?,
        address: String,
        isPro: Bool,
        onAutoFinish: @escaping (EvidenceLog?) -> Void
    ) async -> Bool {
        guard !isRecording else { return false }
        errorMessage = nil

        let hasPermission = await ensurePermission()
        guard hasPermission else { return false }

        let fileName = "rec_\(Int(Date().timeIntervalSince1970))_\(UUID().uuidString.prefix(6)).m4a"
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let fileURL = documents.appendingPathComponent(fileName)

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100.0,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetooth])
            try session.setActive(true)

            let audioRecorder = try AVAudioRecorder(url: fileURL, settings: settings)
            audioRecorder.delegate = self
            audioRecorder.prepareToRecord()
            guard audioRecorder.record() else {
                errorMessage = String(localized: "error_recording_start_failed")
                return false
            }

            recorder = audioRecorder
            currentFileName = fileName
            currentCoordinate = coordinate
            currentAddress = address
            isProUser = isPro
            self.onAutoFinish = onAutoFinish
            elapsedSeconds = 0
            isRecording = true

            startTimer()
            AppLogger.audio.info("緊急録音開始: \(fileName)")
            return true
        } catch {
            AppLogger.audio.error("緊急録音開始エラー: \(error.localizedDescription)")
            errorMessage = String(localized: "error_recording_start_failed")
            return false
        }
    }

    /// 録音を停止し、EvidenceLogを生成して返す
    func stopRecording() -> EvidenceLog? {
        guard isRecording else { return nil }
        timer?.invalidate()
        timer = nil
        recorder?.stop()
        recorder = nil
        isRecording = false

        do {
            try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        } catch {
            AppLogger.audio.debug("AudioSession停止通知エラー: \(error.localizedDescription)")
        }

        guard let fileName = currentFileName else { return nil }
        let log = EvidenceLog(
            createdAt: Date(),
            mediaType: "audio",
            fileName: fileName,
            durationSeconds: elapsedSeconds,
            latitude: currentCoordinate?.latitude ?? 0.0,
            longitude: currentCoordinate?.longitude ?? 0.0,
            address: currentAddress.isEmpty ? String(localized: "address_unknown") : currentAddress
        )
        currentFileName = nil
        AppLogger.audio.info("緊急録音保存: \(fileName) (\(self.elapsedSeconds)秒)")
        return log
    }

    /// 無料版の保存件数上限（直近3件）を超えた古いファイルを削除する
    static func enforceFreeRetentionLimit(modelContext: ModelContext, isPro: Bool) {
        guard !isPro else { return }
        let descriptor = FetchDescriptor<EvidenceLog>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        do {
            let logs = try modelContext.fetch(descriptor)
            if logs.count > freeMaxSavedCount {
                for oldLog in logs.dropFirst(freeMaxSavedCount) {
                    try? FileManager.default.removeItem(at: oldLog.fileURL)
                    modelContext.delete(oldLog)
                }
                try modelContext.save()
                AppLogger.storage.info("無料版上限により古い証拠ログを整理しました")
            }
        } catch {
            AppLogger.storage.error("証拠ログ整理エラー: \(error.localizedDescription)")
        }
    }

    var formattedElapsedTime: String {
        let minutes = elapsedSeconds / 60
        let seconds = elapsedSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.isRecording else { return }
                self.elapsedSeconds += 1
                // 無料版は最大60秒で自動終了
                if !self.isProUser && self.elapsedSeconds >= Self.freeMaxDurationSeconds {
                    let log = self.stopRecording()
                    self.onAutoFinish?(log)
                }
            }
        }
    }
}
