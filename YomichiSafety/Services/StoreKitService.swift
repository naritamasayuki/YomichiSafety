import Foundation
import StoreKit
import Observation

/// StoreKit 2 による買い切り課金（非消耗型）管理サービス
@Observable
@MainActor
final class StoreKitService {
    static let proLifetimeProductID = "com.shirokumacamp.yomichisafety.pro.lifetime"

    var proProduct: Product?
    var isProPurchased = false
    var isPurchasing = false
    var statusMessage: String?

    private var transactionListener: Task<Void, Never>?

    init() {
        transactionListener = listenForTransactions()
        Task {
            await loadProducts()
            await refreshEntitlements()
        }
    }

    /// 商品情報を App Store / StoreKit 設定から取得
    func loadProducts() async {
        do {
            let products = try await Product.products(for: [Self.proLifetimeProductID])
            proProduct = products.first
            AppLogger.store.info("StoreKit商品取得成功: \(products.count)件")
        } catch {
            AppLogger.store.error("StoreKit商品取得失敗: \(error.localizedDescription)")
        }
    }

    /// 買い切りプロプランを購入する
    func purchasePro() async {
        guard let product = proProduct else {
            await loadProducts()
            guard let retryProduct = proProduct else {
                statusMessage = String(localized: "store_product_unavailable")
                return
            }
            await executePurchase(retryProduct)
            return
        }
        await executePurchase(product)
    }

    /// 購入を復元する
    func restorePurchases() async {
        statusMessage = nil
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            statusMessage = isProPurchased
                ? String(localized: "store_restore_success")
                : String(localized: "store_restore_empty")
        } catch {
            AppLogger.store.error("購入復元失敗: \(error.localizedDescription)")
            statusMessage = String(localized: "store_restore_failed")
        }
    }

    /// 現在の購入状態を再検証する
    func refreshEntitlements() async {
        var unlocked = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Self.proLifetimeProductID,
               transaction.revocationDate == nil {
                unlocked = true
            }
        }
        isProPurchased = unlocked
    }

    /// 購入状態の判定ロジック（テスト用純粋関数）
    nonisolated static func isEntitled(productIDs: Set<String>) -> Bool {
        productIDs.contains(proLifetimeProductID)
    }

    private func executePurchase(_ product: Product) async {
        isPurchasing = true
        statusMessage = nil
        defer { isPurchasing = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    await transaction.finish()
                    await refreshEntitlements()
                    statusMessage = String(localized: "store_purchase_success")
                    AppLogger.store.info("Proプラン購入完了")
                case .unverified(_, let error):
                    AppLogger.store.error("購入検証失敗: \(error.localizedDescription)")
                    statusMessage = String(localized: "store_purchase_failed")
                }
            case .userCancelled:
                AppLogger.store.info("購入がユーザーによりキャンセルされました")
            case .pending:
                statusMessage = String(localized: "store_purchase_pending")
            @unknown default:
                break
            }
        } catch {
            AppLogger.store.error("購入処理エラー: \(error.localizedDescription)")
            statusMessage = String(localized: "store_purchase_failed")
        }
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result {
                    await transaction.finish()
                    await self?.refreshEntitlements()
                }
            }
        }
    }
}
