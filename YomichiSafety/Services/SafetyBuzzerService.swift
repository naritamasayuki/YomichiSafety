import Foundation
import AVFoundation
import Observation

/// 撃退モード（防犯ブザー＋フラッシュライト点滅）を管理するサービス
@Observable
@MainActor
final class SafetyBuzzerService {
    var isActive = false
    var errorMessage: String?

    private var audioPlayer: AVAudioPlayer?
    private var torchTimer: Timer?
    private var isTorchOn = false

    /// 防犯ブザーとフラッシュライト点滅を開始する
    func start() {
        guard !isActive else { return }
        errorMessage = nil

        do {
            let session = AVAudioSession.sharedInstance()
            // マナーモードを貫通して大音量で鳴動させるため .playback を指定
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true)
        } catch {
            AppLogger.audio.error("ブザー用AudioSession設定エラー: \(error.localizedDescription)")
            errorMessage = String(localized: "error_audio_session")
        }

        if let url = Bundle.main.url(forResource: "buzzer_alarm", withExtension: "m4a") {
            do {
                let player = try AVAudioPlayer(contentsOf: url)
                player.numberOfLoops = -1
                player.volume = 1.0
                player.prepareToPlay()
                player.play()
                audioPlayer = player
            } catch {
                AppLogger.audio.error("ブザー再生エラー: \(error.localizedDescription)")
                errorMessage = String(localized: "error_buzzer_playback")
            }
        } else {
            AppLogger.audio.error("buzzer_alarm.m4a がバンドルに見つかりません")
        }

        startTorchBlinking()
        isActive = true
        AppLogger.audio.info("防犯ブザー（撃退モード）を開始しました")
    }

    /// 防犯ブザーとフラッシュライトを停止する
    func stop() {
        audioPlayer?.stop()
        audioPlayer = nil
        stopTorchBlinking()
        isActive = false

        do {
            try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        } catch {
            AppLogger.audio.debug("AudioSession非アクティブ化スキップ: \(error.localizedDescription)")
        }
        AppLogger.audio.info("防犯ブザー（撃退モード）を停止しました")
    }

    /// 開始／停止を切り替える
    func toggle() {
        if isActive {
            stop()
        } else {
            start()
        }
    }

    private func startTorchBlinking() {
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else {
            return
        }
        torchTimer?.invalidate()
        torchTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.toggleTorch()
            }
        }
    }

    private func toggleTorch() {
        guard isActive else { return }
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else { return }
        do {
            try device.lockForConfiguration()
            isTorchOn.toggle()
            if isTorchOn {
                try device.setTorchModeOn(level: AVCaptureDevice.maxAvailableTorchLevel)
            } else {
                device.torchMode = .off
            }
            device.unlockForConfiguration()
        } catch {
            AppLogger.audio.warning("フラッシュライト制御エラー: \(error.localizedDescription)")
        }
    }

    private func stopTorchBlinking() {
        torchTimer?.invalidate()
        torchTimer = nil
        isTorchOn = false
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else { return }
        do {
            try device.lockForConfiguration()
            device.torchMode = .off
            device.unlockForConfiguration()
        } catch {
            AppLogger.audio.debug("フラッシュライト消灯エラー: \(error.localizedDescription)")
        }
    }
}
