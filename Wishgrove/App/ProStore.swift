import Foundation
import StoreKit

/// StoreKit 2 的最小封装：只负责三件事——取商品、发起购买、维护权益。
/// 价格一律来自 StoreKit（`displayPrice`），界面不写死任何金额。
@MainActor
final class ProStore: ObservableObject {
    static let shared = ProStore()

    static let monthlyID = "com.zhizhuo.wishgrove.pro.monthly"
    static let yearlyID = "com.zhizhuo.wishgrove.pro.yearly"
    static let lifetimeID = "com.zhizhuo.wishgrove.pro.lifetime"

    /// 展示顺序：终身在前（主推），其次按年、按月。
    static let productIDs = [lifetimeID, yearlyID, monthlyID]

    @Published private(set) var products: [Product] = []
    @Published private(set) var isEntitled = ProEntitlement.isEntitled
    @Published private(set) var activeProductID: String?
    @Published private(set) var expirationDate: Date?
    @Published private(set) var isLoading = false
    @Published private(set) var isPurchasing = false
    @Published private(set) var didFailLoading = false
    @Published var message: String?

    private var updatesTask: Task<Void, Never>?

    private init() {
        updatesTask = Task { [weak self] in
            for await result in Transaction.updates {
                guard case .verified(let transaction) = result else { continue }
                await transaction.finish()
                await self?.refreshEntitlements()
            }
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    // MARK: - Loading

    func loadIfNeeded() async {
        if products.isEmpty {
            await load()
        } else {
            await refreshEntitlements()
        }
    }

    private func load() async {
        guard !isLoading else { return }
        isLoading = true
        didFailLoading = false

        do {
            let fetched = try await Product.products(for: Self.productIDs)
            products = Self.productIDs.compactMap { id in
                fetched.first { $0.id == id }
            }
            didFailLoading = products.isEmpty
        } catch {
            didFailLoading = true
            print("Wishgrove product load failed: \(error)")
        }

        isLoading = false
        await refreshEntitlements()
    }

    // MARK: - Buying

    @discardableResult
    func purchase(_ product: Product) async -> Bool {
        guard !isPurchasing else { return false }
        isPurchasing = true
        message = nil
        defer { isPurchasing = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try Self.verified(verification)
                await transaction.finish()
                await refreshEntitlements()
                return isEntitled
            case .userCancelled:
                return false
            case .pending:
                message = "Waiting for approval. Pro turns on as soon as it's approved."
                return false
            @unknown default:
                return false
            }
        } catch {
            message = "The purchase didn't go through. Please try again."
            print("Wishgrove purchase failed: \(error)")
            return false
        }
    }

    func restore() async {
        guard !isLoading else { return }
        isLoading = true
        message = nil

        do {
            try await AppStore.sync()
        } catch {
            message = "Couldn't reach the App Store. Check your connection and try again."
            print("Wishgrove restore failed: \(error)")
        }

        await refreshEntitlements()
        isLoading = false

        if !isEntitled && message == nil {
            message = "No Pro purchase found on this Apple ID."
        }
    }

    // MARK: - Entitlement

    func refreshEntitlements() async {
        var activeTransaction: Transaction?

        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            guard transaction.revocationDate == nil else { continue }
            guard Self.productIDs.contains(transaction.productID) else { continue }

            if let current = activeTransaction {
                // 同时存在多条权益时，优先终身；订阅取到期最晚的一条用于展示/缓存。
                if transaction.productID == Self.lifetimeID {
                    activeTransaction = transaction
                } else if current.productID != Self.lifetimeID,
                          let newExpiry = transaction.expirationDate,
                          let currentExpiry = current.expirationDate,
                          newExpiry > currentExpiry {
                    activeTransaction = transaction
                }
            } else {
                activeTransaction = transaction
            }
        }

        let entitled = activeTransaction != nil
        isEntitled = entitled
        activeProductID = activeTransaction?.productID
        expirationDate = activeTransaction?.expirationDate
        ProEntitlement.setCached(entitled)
    }

    // MARK: - Helpers

    func product(id: String) -> Product? {
        products.first { $0.id == id }
    }

    /// 免费试用文案只从商品的 introductory offer 生成，读不到就不写试用。
    static func introTrialText(for product: Product) -> String? {
        guard let offer = product.subscription?.introductoryOffer,
              offer.paymentMode == .freeTrial
        else { return nil }

        let value = offer.period.value
        let unit: String
        switch offer.period.unit {
        case .day: unit = value == 1 ? "day" : "days"
        case .week: unit = value == 1 ? "week" : "weeks"
        case .month: unit = value == 1 ? "month" : "months"
        case .year: unit = value == 1 ? "year" : "years"
        @unknown default: return nil
        }
        return "\(value)-\(unit) free trial"
    }

    private static func verified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .verified(let safe):
            return safe
        case .unverified:
            throw StoreError.failedVerification
        }
    }

    private enum StoreError: Error {
        case failedVerification
    }
}
