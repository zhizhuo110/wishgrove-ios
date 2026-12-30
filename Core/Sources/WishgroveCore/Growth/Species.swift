import Foundation

public enum Species: String, Codable, Equatable, Sendable, CaseIterable {
    case oak
    case cherry
    case pine
    case olive

    /// 树种按终身累计有效记录日解锁；年度阶段重置不会重新锁定已解锁树种。
    public var requiredLifetimeDays: Int {
        switch self {
        case .oak: return 0
        case .cherry: return 30
        case .pine: return 90
        case .olive: return 180
        }
    }

    public var displayName: String {
        switch self {
        case .oak: return "Oak"
        case .cherry: return "Cherry"
        case .pine: return "Pine"
        case .olive: return "Olive"
        }
    }

    public func isUnlocked(lifetimeRecordedDays: Int) -> Bool {
        lifetimeRecordedDays >= requiredLifetimeDays
    }
}
