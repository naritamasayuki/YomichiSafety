import SwiftUI

/// ダミー電話のボイス選択・着信タイマー設定シート
struct FakeCallLauncherSheet: View {
    @Environment(\.dismiss) private var dismiss

    @State private var selectedVoice: FakeCallVoice = .brother
    @State private var selectedDelay: FakeCallDelayOption = .immediate

    let isPro: Bool
    let onStartCall: (FakeCallVoice, FakeCallDelayOption) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section(String(localized: "fake_call_select_voice")) {
                    ForEach(FakeCallVoice.allCases) { voice in
                        let locked = voice.isProOnly && !isPro
                        Button {
                            if !locked {
                                selectedVoice = voice
                            }
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 6) {
                                        Text(voice.localizedCallerName)
                                            .font(.headline)
                                            .foregroundStyle(locked ? .secondary : .primary)
                                        if locked {
                                            Text("PRO")
                                                .font(.caption2.bold())
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color.orange.opacity(0.2))
                                                .foregroundStyle(.orange)
                                                .clipShape(Capsule())
                                        }
                                    }
                                    Text(voice.localizedSubtitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if selectedVoice == voice {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.blue)
                                }
                            }
                        }
                        .disabled(locked)
                    }
                }

                Section(String(localized: "fake_call_select_delay")) {
                    ForEach(FakeCallDelayOption.allCases) { option in
                        let locked = option.isProOnly && !isPro
                        Button {
                            if !locked {
                                selectedDelay = option
                            }
                        } label: {
                            HStack {
                                Text(option.localizedTitle)
                                    .foregroundStyle(locked ? .secondary : .primary)
                                if locked {
                                    Text("PRO")
                                        .font(.caption2.bold())
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.orange.opacity(0.2))
                                        .foregroundStyle(.orange)
                                        .clipShape(Capsule())
                                }
                                Spacer()
                                if selectedDelay == option {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.blue)
                                }
                            }
                        }
                        .disabled(locked)
                    }
                }

                Section(String(localized: "fake_call_script_section")) {
                    Text(selectedVoice.localizedScript)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineSpacing(5)
                        .padding(.vertical, 4)
                }
            }
            .navigationTitle(String(localized: "action_fake_call"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "common_cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "fake_call_start_button")) {
                        onStartCall(selectedVoice, selectedDelay)
                        dismiss()
                    }
                }
            }
        }
    }
}
