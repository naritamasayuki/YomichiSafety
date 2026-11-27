import Foundation
import AVFoundation
import CoreLocation
import Observation

/// AVCaptureSession を利用したワンタップ緊急動画撮影サービス
@Observable
@MainActor
final class EmergencyVideoRecorderService: NSObject, AVCaptureFileOutputRecordingDelegate {
    var isRecording = false
    var elapsedSeconds = 0
    var errorMessage: String?

    let captureSession = AVCaptureSession()
    private let movieOutput = AVCaptureMovieFileOutput()
    private var timer: Timer?
    private var isConfigured = false
    private var currentFileName: String?
    private var currentCoordinate: CLLocationCoordinate2D?
    private var currentAddress: String = ""
    private var isProUser = false
    private var completionHandler: ((EvidenceLog?) -> Void)?

    /// カメラおよびマイク権限を確認し、セッションを初期化する
    func prepareSession() async -> Bool {
        let videoGranted = await ensureVideoPermission()
        let audioGranted = await AVAudioApplication.requestRecordPermission()
        guard videoGranted && audioGranted else {
            errorMessage = String(localized: "error_camera_or_mic_denied")
            return false
        }

        if !isConfigured {
            configureCaptureSession()
        }
        if !captureSession.isRunning {
            let session = captureSession
            Task.detached(priority: .userInitiated) {
                session.startRunning()
            }
        }
        return true
    }

    /// 動画撮影を開始する
    func startRecording(
        coordinate: CLLocationCoordinate2D?,
        address: String,
        isPro: Bool,
        onFinish: @escaping (EvidenceLog?) -> Void
    ) {
        guard !isRecording else { return }
        errorMessage = nil

        let fileName = "vid_\(Int(Date().timeIntervalSince1970))_\(UUID().uuidString.prefix(6)).mp4"
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let fileURL = documents.appendingPathComponent(fileName)

        currentFileName = fileName
        currentCoordinate = coordinate
        currentAddress = address
        isProUser = isPro
        completionHandler = onFinish
        elapsedSeconds = 0

        movieOutput.startRecording(to: fileURL, recordingDelegate: self)
        isRecording = true
        startTimer()
        AppLogger.audio.info("緊急動画撮影開始: \(fileName)")
    }

    /// 動画撮影を停止する
    func stopRecording() {
        guard isRecording else { return }
        timer?.invalidate()
        timer = nil
        movieOutput.stopRecording()
        isRecording = false
    }

    /// セッションを終了する
    func teardownSession() {
        stopRecording()
        if captureSession.isRunning {
            let session = captureSession
            Task.detached {
                session.stopRunning()
            }
        }
    }

    var formattedElapsedTime: String {
        FakeCallManager.formatElapsedTime(elapsedSeconds)
    }

    private func ensureVideoPermission() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            return true
        case .notDetermined:
            return await AVCaptureDevice.requestAccess(for: .video)
        case .denied, .restricted:
            return false
        @unknown default:
            return false
        }
    }

    private func configureCaptureSession() {
        captureSession.beginConfiguration()
        captureSession.sessionPreset = .high

        if let videoDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
           let videoInput = try? AVCaptureDeviceInput(device: videoDevice),
           captureSession.canAddInput(videoInput) {
            captureSession.addInput(videoInput)
        }

        if let audioDevice = AVCaptureDevice.default(for: .audio),
           let audioInput = try? AVCaptureDeviceInput(device: audioDevice),
           captureSession.canAddInput(audioInput) {
            captureSession.addInput(audioInput)
        }

        if captureSession.canAddOutput(movieOutput) {
            captureSession.addOutput(movieOutput)
        }
        captureSession.commitConfiguration()
        isConfigured = true
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.isRecording else { return }
                self.elapsedSeconds += 1
                if !self.isProUser && self.elapsedSeconds >= EmergencyRecorderService.freeMaxDurationSeconds {
                    self.stopRecording()
                }
            }
        }
    }

    nonisolated func fileOutput(
        _ output: AVCaptureFileOutput,
        didFinishRecordingTo outputFileURL: URL,
        from connections: [AVCaptureConnection],
        error: Error?
    ) {
        Task { @MainActor in
            let savedName = self.currentFileName
            let duration = self.elapsedSeconds
            let coord = self.currentCoordinate
            let addr = self.currentAddress
            self.currentFileName = nil

            if let error {
                AppLogger.audio.error("緊急動画保存エラー: \(error.localizedDescription)")
                self.errorMessage = String(localized: "error_recording_start_failed")
                self.completionHandler?(nil)
                return
            }

            guard let fileName = savedName else {
                self.completionHandler?(nil)
                return
            }

            let log = EvidenceLog(
                createdAt: Date(),
                mediaType: "video",
                fileName: fileName,
                durationSeconds: duration,
                latitude: coord?.latitude ?? 0.0,
                longitude: coord?.longitude ?? 0.0,
                address: addr.isEmpty ? String(localized: "address_unknown") : addr
            )
            AppLogger.audio.info("緊急動画保存完了: \(fileName) (\(duration)秒)")
            self.completionHandler?(log)
        }
    }
}
