import SwiftUI
import SwiftData
import AVFoundation
import AVKit

/// 記録ログ画面：証拠保全録音の一覧・再生・共有およびヒヤリハットメモ管理
struct EvidenceLogsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \EvidenceLog.createdAt, order: .reverse) private var logs: [EvidenceLog]
    @Query(sort: \NearMissMemo.createdAt, order: .reverse) private var memos: [NearMissMemo]

    @State private var selectedSegment = 0
    @State private var audioPlayer = LogAudioPlayer()
    @State private var playingVideoLog: EvidenceLog?

    let storeKit: StoreKitService

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("", selection: $selectedSegment) {
                    Text(String(localized: "logs_segment_evidence")).tag(0)
                    Text(String(localized: "logs_segment_memos")).tag(1)
                }
                .pickerStyle(.segmented)
                .padding()

                if selectedSegment == 0 {
                    evidenceList
                } else {
                    memoList
                }
            }
            .navigationTitle(String(localized: "tab_logs"))
        }
    }

    @ViewBuilder
    private var evidenceList: some View {
        if logs.isEmpty {
            ContentUnavailableView(
                String(localized: "logs_empty_title"),
                systemImage: "waveform",
                description: Text(String(localized: "logs_empty_description"))
            )
        } else {
            List {
                if !storeKit.isProPurchased {
                    Text(String(localized: "logs_free_retention_note"))
                        .font(.caption)
                        .foregroundStyle(.orange)
                }

                ForEach(logs) { log in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: log.mediaType == "video" ? "video.fill" : "mic.fill")
                                .foregroundStyle(log.mediaType == "video" ? .pink : .red)
                            Text(log.createdAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.headline)
                            Spacer()
                            Text("\(log.durationSeconds)s")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }

                        if !log.address.isEmpty {
                            Label(log.address, systemImage: "location.fill")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        HStack(spacing: 16) {
                            Button {
                                if log.mediaType == "video" {
                                    audioPlayer.stop()
                                    playingVideoLog = log
                                } else {
                                    audioPlayer.togglePlay(log: log)
                                }
                            } label: {
                                Label(
                                    audioPlayer.playingLogID == log.id
                                        ? String(localized: "logs_stop_playback")
                                        : String(localized: "logs_play"),
                                    systemImage: audioPlayer.playingLogID == log.id ? "stop.circle.fill" : "play.circle.fill"
                                )
                            }
                            .buttonStyle(.bordered)
                            .disabled(!log.fileExists)

                            if log.fileExists {
                                ShareLink(item: log.fileURL) {
                                    Label(String(localized: "logs_share"), systemImage: "square.and.arrow.up")
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
                .onDelete(perform: deleteLogs)
            }
            .sheet(item: $playingVideoLog) { videoLog in
                NavigationStack {
                    VideoPlayer(player: AVPlayer(url: videoLog.fileURL))
                        .ignoresSafeArea(edges: .bottom)
                        .navigationTitle(videoLog.createdAt.formatted(date: .abbreviated, time: .shortened))
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button(String(localized: "common_ok")) {
                                    playingVideoLog = nil
                                }
                            }
                        }
                }
            }
        }
    }

    @ViewBuilder
    private var memoList: some View {
        if memos.isEmpty {
            ContentUnavailableView(
                String(localized: "memos_empty_title"),
                systemImage: "pin.slash",
                description: Text(String(localized: "memos_empty_description"))
            )
        } else {
            List {
                ForEach(memos) { memo in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Label(memo.title, systemImage: memo.category.systemImageName)
                                .font(.headline)
                            Spacer()
                            Text(memo.createdAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if !memo.detail.isEmpty {
                            Text(memo.detail)
                                .font(.subheadline)
                        }
                        if !memo.address.isEmpty {
                            Text(memo.address)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .onDelete(perform: deleteMemos)
            }
        }
    }

    private func deleteLogs(at offsets: IndexSet) {
        for index in offsets {
            let log = logs[index]
            if audioPlayer.playingLogID == log.id {
                audioPlayer.stop()
            }
            try? FileManager.default.removeItem(at: log.fileURL)
            modelContext.delete(log)
        }
        try? modelContext.save()
    }

    private func deleteMemos(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(memos[index])
        }
        try? modelContext.save()
    }
}

/// 記録ログ再生用プレイヤー
@Observable
@MainActor
private final class LogAudioPlayer: NSObject, AVAudioPlayerDelegate {
    var playingLogID: UUID?
    private var player: AVAudioPlayer?

    func togglePlay(log: EvidenceLog) {
        if playingLogID == log.id {
            stop()
            return
        }
        stop()

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)

            let audioPlayer = try AVAudioPlayer(contentsOf: log.fileURL)
            audioPlayer.delegate = self
            audioPlayer.play()
            player = audioPlayer
            playingLogID = log.id
        } catch {
            AppLogger.audio.error("ログ再生エラー: \(error.localizedDescription)")
            stop()
        }
    }

    func stop() {
        player?.stop()
        player = nil
        playingLogID = nil
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.stop()
        }
    }
}
