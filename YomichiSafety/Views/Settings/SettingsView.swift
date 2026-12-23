import SwiftUI
import SwiftData
import StoreKit

/// 設定画面（緊急連絡先・買い切り課金・iCloudバックアップ・防犯グッズPR・アプリ共有・免責事項）
struct SettingsView: View {
    @AppStorage("emergency_contact_phone") private var emergencyPhone = ""
    @AppStorage("emergency_contact_name") private var emergencyName = ""
    @AppStorage(CloudBackupService.backupEnabledKey) private var isICloudBackupEnabled = true
    @Query(sort: \EvidenceLog.createdAt, order: .reverse) private var evidenceLogs: [EvidenceLog]
    @Environment(\.openURL) private var openURL
    @Environment(\.requestReview) private var requestReview

    @State private var cloudBackup = CloudBackupService()
    let storeKit: StoreKitService

    var body: some View {
        NavigationStack {
            Form {
                // 買い切りプロプラン
                Section {
                    if storeKit.isProPurchased {
                        Label(String(localized: "settings_pro_active"), systemImage: "checkmark.seal.fill")
                            .foregroundStyle(.green)
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(String(localized: "settings_pro_title"))
                                .font(.headline)
                            Text(String(localized: "settings_pro_description"))
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            Button {
                                Task { await storeKit.purchasePro() }
                            } label: {
                                HStack {
                                    Text(String(localized: "settings_pro_buy_button"))
                                    Spacer()
                                    if let product = storeKit.proProduct {
                                        Text(product.displayPrice)
                                            .bold()
                                    }
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(storeKit.isPurchasing)
                        }
                        .padding(.vertical, 4)

                        Button(String(localized: "settings_pro_restore")) {
                            Task { await storeKit.restorePurchases() }
                        }
                    }

                    if let status = storeKit.statusMessage {
                        Text(status)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text(String(localized: "settings_section_plan"))
                }

                // iCloud 自動バックアップ（Pro限定）
                Section {
                    if storeKit.isProPurchased {
                        Toggle(String(localized: "settings_icloud_toggle"), isOn: $isICloudBackupEnabled)

                        Button {
                            Task {
                                await cloudBackup.syncEvidenceFiles(logs: evidenceLogs, isPro: true)
                            }
                        } label: {
                            HStack {
                                Text(String(localized: "settings_icloud_sync_now"))
                                Spacer()
                                if cloudBackup.isSyncing {
                                    ProgressView()
                                }
                            }
                        }
                        .disabled(!isICloudBackupEnabled || cloudBackup.isSyncing)

                        if let status = cloudBackup.statusMessage {
                            Text(status)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        Label(String(localized: "settings_icloud_pro_locked"), systemImage: "icloud.slash")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text(String(localized: "settings_section_icloud"))
                } footer: {
                    Text(String(localized: "settings_icloud_footer"))
                }

                // 緊急連絡先（SMS連携）
                Section {
                    TextField(String(localized: "settings_contact_name_placeholder"), text: $emergencyName)
                    TextField(String(localized: "settings_contact_phone_placeholder"), text: $emergencyPhone)
                        .keyboardType(.phonePad)
                } header: {
                    Text(String(localized: "settings_section_emergency_contact"))
                } footer: {
                    Text(String(localized: "settings_contact_footer"))
                }

                // おすすめ防犯グッズ（Amazonアソシエイト PR表記必須）
                Section {
                    ForEach(AffiliateService.RecommendedItem.allCases) { item in
                        Button {
                            if let url = AffiliateService.amazonSearchURL(for: item.searchKeyword) {
                                openURL(url)
                            }
                        } label: {
                            HStack {
                                Text("PR")
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.secondary.opacity(0.2))
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                                Text(item.localizedTitle)
                                Spacer()
                                Image(systemName: "arrow.up.right.square")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                } header: {
                    Text(String(localized: "settings_section_safety_gear"))
                } footer: {
                    Text(String(localized: "settings_pr_disclaimer"))
                }

                // 大切な人に教える・レビューで応援
                Section {
                    if let appStoreURL = URL(string: "https://apps.apple.com/app/id6840279783") {
                        ShareLink(
                            item: appStoreURL,
                            message: Text(String(localized: "settings_share_app_message"))
                        ) {
                            Label(String(localized: "settings_share_app_title"), systemImage: "person.2.fill")
                        }
                    }

                    Button {
                        requestReview()
                    } label: {
                        Label(String(localized: "settings_rate_app_title"), systemImage: "star.bubble.fill")
                    }
                } header: {
                    Text(String(localized: "settings_section_share"))
                }

                // 免責事項・プライバシー
                Section {
                    Text(String(localized: "settings_disclaimer_body"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } header: {
                    Text(String(localized: "settings_section_disclaimer"))
                }

                if !storeKit.isProPurchased {
                    Section {
                        AdBannerView()
                            .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                            .listRowBackground(Color.clear)
                    }
                }
            }
            .navigationTitle(String(localized: "tab_settings"))
        }
    }
}
