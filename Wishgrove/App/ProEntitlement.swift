import Foundation

/// M1 的 Pro 权益占位。StoreKit 2 尚未接入，这里只提供一处可替换的判定来源：
/// 接入内购后把 `isEntitled` 换成读取已验证的 `Transaction.currentEntitlements`。
enum ProEntitlement {
    static let defaultsKey = "wg.proEntitled"

    static var isEntitled: Bool {
        UserDefaults.standard.bool(forKey: defaultsKey)
    }

    #if DEBUG
    /// 仅本地调试用：模拟已购买 Pro，方便在模拟器/真机核对 Pro 纸色。
    static func setEntitled(_ value: Bool) {
        UserDefaults.standard.set(value, forKey: defaultsKey)
    }
    #endif
}
