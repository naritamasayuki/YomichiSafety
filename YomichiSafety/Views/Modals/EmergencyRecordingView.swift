import SwiftUI

/// 緊急記録モーダル（RECインジケーター明示・審査対策＋抑止力）
struct EmergencyRecordingView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var pulse = false

    let recorder: EmergencyRecorderService
    let currentAddress: String
    let isPro: Bool
    let onStop: () -> Void

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 32) {
                // 上部RECバッジ
                HStack(spacing: 12) {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 18, height: 18)
                        .opacity(pulse ? 1.0 : 0.25)
                        .animation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true), value: pulse)

                    Text(String(localized: "rec_indicator_title"))
                        .font(.title2.bold())
                        .foregroundStyle(.red)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(Color.red.opacity(0.15))
                .clipShape(Capsule())
                .padding(.top, 40)

                Spacer()

                // 経過時間
                VStack(spacing: 10) {
                    Text(recorder.formattedElapsedTime)
                        .font(.system(size: 64, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white)

                    if !isPro {
                        Text(String(localized: "rec_free_limit_badge"))
                            .font(.caption)
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .background(Color.orange.opacity(0.2))
                            .clipShape(Capsule())
                    }
                }

                // 現在住所
                VStack(spacing: 6) {
                    Label(String(localized: "rec_current_location"), systemImage: "location.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(currentAddress.isEmpty ? String(localized: "address_resolving") : currentAddress)
                        .font(.subheadline)
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }

                Text(String(localized: "rec_deterrence_note"))
                    .font(.footnote)
                    .foregroundStyle(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

                Spacer()

                // 停止ボタン
                Button {
                    onStop()
                    dismiss()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "stop.fill")
                        Text(String(localized: "rec_stop_and_save"))
                            .fontWeight(.bold)
                    }
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(Color.red)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 40)
            }
        }
        .onAppear {
            pulse = true
        }
        .interactiveDismissDisabled()
    }
}
