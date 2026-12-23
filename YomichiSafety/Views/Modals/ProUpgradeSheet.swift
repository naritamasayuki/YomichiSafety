import SwiftUI
import StoreKit

/// ルート診断無料回数上限到達時などに表示する Pro プラン（買い切り）価値訴求シート
struct ProUpgradeSheet: View {
    @Environment(\.dismiss) private var dismiss
    let storeKit: StoreKitService
    let triggeredByLimitReached: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    headerSection
                    benefitsCard
                    purchaseActionsSection
                }
                .padding()
            }
            .navigationTitle(String(localized: "pro_sheet_nav_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "common_close")) {
                        dismiss()
                    }
                }
            }
            .onChange(of: storeKit.isProPurchased) { _, isPro in
                if isPro {
                    dismiss()
                }
            }
        }
    }

    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "shield.checkered")
                .font(.system(size: 52))
                .foregroundStyle(.blue)
                .padding(.top, 8)

            Text(
                triggeredByLimitReached
                    ? String(localized: "pro_sheet_limit_title")
                    : String(localized: "settings_pro_title")
            )
            .font(.title3.bold())
            .multilineTextAlignment(.center)

            Text(
                triggeredByLimitReached
                    ? String(localized: "pro_sheet_limit_subtitle")
                    : String(localized: "settings_pro_description")
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
        }
    }

    private var benefitsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            benefitRow(
                icon: "infinity",
                color: .blue,
                title: String(localized: "pro_benefit_unlimited_title"),
                description: String(localized: "pro_benefit_unlimited_desc")
            )
            Divider()
            benefitRow(
                icon: "nosign",
                color: .orange,
                title: String(localized: "pro_benefit_no_ads_title"),
                description: String(localized: "pro_benefit_no_ads_desc")
            )
            Divider()
            benefitRow(
                icon: "icloud.and.arrow.up",
                color: .teal,
                title: String(localized: "pro_benefit_icloud_title"),
                description: String(localized: "pro_benefit_icloud_desc")
            )
            Divider()
            benefitRow(
                icon: "checkmark.seal.fill",
                color: .green,
                title: String(localized: "pro_benefit_lifetime_title"),
                description: String(localized: "pro_benefit_lifetime_desc")
            )
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func benefitRow(icon: String, color: Color, title: String, description: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.bold())
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var purchaseActionsSection: some View {
        VStack(spacing: 12) {
            Button {
                Task { await storeKit.purchasePro() }
            } label: {
                HStack {
                    if storeKit.isPurchasing {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Text(String(localized: "settings_pro_buy_button"))
                            .bold()
                        if let product = storeKit.proProduct {
                            Text("(\(product.displayPrice))")
                                .bold()
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(storeKit.isPurchasing)

            Button(String(localized: "settings_pro_restore")) {
                Task { await storeKit.restorePurchases() }
            }
            .font(.footnote)
            .disabled(storeKit.isPurchasing)

            if let status = storeKit.statusMessage {
                Text(status)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
    }
}
