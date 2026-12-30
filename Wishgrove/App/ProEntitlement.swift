import Foundation

/// Pro 权益的唯一读取口。StoreKit 验证结果会缓存到本地，因此断网启动也记得“已购买”；
/// 真实校验仍以 `ProStore` 里的 `Transaction.currentEntitlements` 为准，缓存只做离线兜底。
enum ProEntitlement {
    static let defaultsKey = "wg.proEntitled"

    static var isEntitled: Bool {
        UserDefaults.standard.bool(forKey: defaultsKey)
    }

    static func setCached(_ value: Bool) {
        UserDefaults.standard.set(value, forKey: defaultsKey)
    }
}
