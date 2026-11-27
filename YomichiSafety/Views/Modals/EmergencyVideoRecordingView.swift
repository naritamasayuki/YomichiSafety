import SwiftUI
import AVFoundation
import CoreLocation

/// 緊急動画撮影モーダル（カメラプレビュー＋RECインジケーター明示）
struct EmergencyVideoRecordingView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var pulse = false

    let videoRecorder: EmergencyVideoRecorderService
    let coordinate: CLLocationCoordinate2D?
    let currentAddress: String
    let isPro: Bool
    let onSaved: (EvidenceLog) -> Void

    var body: some View {
        ZStack {
            CameraPreviewLayerView(session: videoRecorder.captureSession)
                .ignoresSafeArea()

            Color.black.opacity(0.25)
                .ignoresSafeArea()

            VStack(spacing: 24) {
                HStack(spacing: 10) {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 16, height: 16)
                        .opacity(pulse ? 1.0 : 0.25)
                        .animation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true), value: pulse)

                    Text(String(localized: "rec_video_indicator_title"))
                        .font(.headline.bold())
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Color.red.opacity(0.85))
                .clipShape(Capsule())
                .padding(.top, 24)

                Spacer()

                VStack(spacing: 8) {
                    Text(videoRecorder.formattedElapsedTime)
                        .font(.system(size: 48, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white)

                    Text(currentAddress.isEmpty ? String(localized: "address_resolving") : currentAddress)
                        .font(.caption)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                        .background(Color.black.opacity(0.6))
                        .clipShape(Capsule())
                }

                Button {
                    videoRecorder.stopRecording()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "stop.fill")
                        Text(String(localized: "rec_stop_and_save"))
                            .fontWeight(.bold)
                    }
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.red)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 32)
            }
        }
        .onAppear {
            pulse = true
            videoRecorder.startRecording(
                coordinate: coordinate,
                address: currentAddress,
                isPro: isPro
            ) { log in
                if let log {
                    onSaved(log)
                }
                videoRecorder.teardownSession()
                dismiss()
            }
        }
        .onDisappear {
            videoRecorder.teardownSession()
        }
        .interactiveDismissDisabled()
    }
}

/// AVCaptureVideoPreviewLayer の SwiftUI ラッパー
private struct CameraPreviewLayerView: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewContainerView {
        let view = PreviewContainerView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewContainerView, context: Context) {
        uiView.previewLayer.session = session
    }

    final class PreviewContainerView: UIView {
        override class var layerClass: AnyClass {
            AVCaptureVideoPreviewLayer.self
        }

        var previewLayer: AVCaptureVideoPreviewLayer {
            layer as! AVCaptureVideoPreviewLayer
        }
    }
}
