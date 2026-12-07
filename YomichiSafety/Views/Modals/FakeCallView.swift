import SwiftUI
import AVFoundation
import UIKit

/// ダミー通話の音声・タイマー管理クラス
@Observable
@MainActor
final class FakeCallManager: NSObject, AVAudioPlayerDelegate {
    var isCalling = false
    var isSpeakerOn = false
    var elapsedSeconds = 0
    var errorMessage: String?

    private var audioPlayer: AVAudioPlayer?
    private var timer: Timer?

    /// 通話開始（ロケールに応じたバンドル内 .m4a ファイルを再生）
    func startCall(baseAudioFileName: String) {
        setupAudioSession(speaker: false)
        errorMessage = nil

        let resolvedName = Self.localizedAudioFileName(baseName: baseAudioFileName, locale: .current)
        guard let url = Bundle.main.url(forResource: resolvedName, withExtension: "m4a")
                ?? Bundle.main.url(forResource: baseAudioFileName, withExtension: "m4a") else {
            AppLogger.audio.error("ダミー通話音声ファイルが見つかりません: \(resolvedName).m4a")
            errorMessage = String(localized: "error_fake_call_audio_missing")
            return
        }

        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.delegate = self
            player.prepareToPlay()
            player.play()
            audioPlayer = player

            isCalling = true
            elapsedSeconds = 0
            startTimer()
            AppLogger.audio.info("ダミー通話開始: \(resolvedName)")
        } catch {
            AppLogger.audio.error("ダミー通話再生エラー: \(error.localizedDescription)")
            errorMessage = String(localized: "error_fake_call_playback")
        }
    }

    /// スピーカーと受話口の切り替え
    func toggleSpeaker() {
        isSpeakerOn.toggle()
        setupAudioSession(speaker: isSpeakerOn)
    }

    /// 通話終了
    func endCall() {
        audioPlayer?.stop()
        audioPlayer = nil
        timer?.invalidate()
        timer = nil
        isCalling = false
        isSpeakerOn = false

        do {
            try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        } catch {
            AppLogger.audio.debug("ダミー通話AudioSession停止スキップ: \(error.localizedDescription)")
        }
    }

    /// ロケールに応じた音声ファイル名解決
    nonisolated static func localizedAudioFileName(baseName: String, locale: Locale) -> String {
        let lang = locale.language.languageCode?.identifier ?? "en"
        if lang == "ja" {
            return baseName
        }
        return "\(baseName)_en"
    }

    /// 経過時間フォーマット (MM:SS)
    nonisolated static func formatElapsedTime(_ totalSeconds: Int) -> String {
        let safeSeconds = max(0, totalSeconds)
        let minutes = safeSeconds / 60
        let seconds = safeSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    var formattedTime: String {
        Self.formatElapsedTime(elapsedSeconds)
    }

    private func setupAudioSession(speaker: Bool) {
        let session = AVAudioSession.sharedInstance()
        do {
            // 受話口から鳴らしつつマナーモードを貫通させるため .playAndRecord + .voiceChat を指定
            try session.setCategory(.playAndRecord, mode: .voiceChat, options: [])
            try session.overrideOutputAudioPort(speaker ? .speaker : .none)
            try session.setActive(true)
        } catch {
            AppLogger.audio.error("ダミー通話AudioSession設定エラー: \(error.localizedDescription)")
        }
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.elapsedSeconds += 1
            }
        }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.endCall()
        }
    }
}

/// ダークトーンの独自通話風UI（iOS標準UIの完コピを避けた設計）
struct FakeCallView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var manager = FakeCallManager()
    @State private var showScript = false

    let callerName: String
    let audioFileName: String
    let scriptText: String

    init(callerName: String, audioFileName: String, scriptText: String = "") {
        self.callerName = callerName
        self.audioFileName = audioFileName
        self.scriptText = scriptText
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(white: 0.12), Color.black],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 36) {
                Spacer()

                VStack(spacing: 12) {
                    Image(systemName: "person.circle.fill")
                        .resizable()
                        .frame(width: 90, height: 90)
                        .foregroundStyle(.gray)

                    Text(callerName)
                        .font(.largeTitle.bold())
                        .foregroundStyle(.white)

                    Text(manager.isCalling ? manager.formattedTime : String(localized: "fake_call_connecting"))
                        .font(.title3.monospacedDigit())
                        .foregroundStyle(.secondary)

                    if let error = manager.errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.orange)
                            .padding(.top, 4)
                    }
                }

                Spacer()

                if showScript && !scriptText.isEmpty {
                    ScrollView {
                        Text(scriptText)
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.9))
                            .lineSpacing(4)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxHeight: 160)
                    .padding(14)
                    .background(Color.white.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal, 24)
                }

                HStack(spacing: 50) {
                    Button {
                        manager.toggleSpeaker()
                    } label: {
                        VStack(spacing: 8) {
                            Image(systemName: manager.isSpeakerOn ? "speaker.wave.3.fill" : "speaker.wave.2")
                                .font(.title)
                                .frame(width: 72, height: 72)
                                .background(manager.isSpeakerOn ? Color.white : Color.white.opacity(0.15))
                                .foregroundStyle(manager.isSpeakerOn ? .black : .white)
                                .clipShape(Circle())

                            Text(String(localized: "fake_call_speaker"))
                                .font(.caption)
                                .foregroundStyle(.white)
                        }
                    }

                    if !scriptText.isEmpty {
                        Button {
                            showScript.toggle()
                        } label: {
                            VStack(spacing: 8) {
                                Image(systemName: showScript ? "text.bubble.fill" : "text.bubble")
                                    .font(.title)
                                    .frame(width: 72, height: 72)
                                    .background(showScript ? Color.white : Color.white.opacity(0.15))
                                    .foregroundStyle(showScript ? .black : .white)
                                    .clipShape(Circle())

                                Text(String(localized: "fake_call_script_toggle"))
                                    .font(.caption)
                                    .foregroundStyle(.white)
                            }
                        }
                    }
                }

                Button {
                    manager.endCall()
                    dismiss()
                } label: {
                    Image(systemName: "phone.down.fill")
                        .font(.title)
                        .frame(width: 76, height: 76)
                        .background(Color.red)
                        .foregroundStyle(.white)
                        .clipShape(Circle())
                }
                .accessibilityLabel(String(localized: "fake_call_end"))
                .padding(.bottom, 50)
            }
        }
        .onAppear {
            UIDevice.current.isProximityMonitoringEnabled = true
            manager.startCall(baseAudioFileName: audioFileName)
        }
        .onDisappear {
            UIDevice.current.isProximityMonitoringEnabled = false
            manager.endCall()
        }
    }
}
