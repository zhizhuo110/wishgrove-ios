import Foundation

public enum FruitState: String, Codable, Equatable, Sendable {
    case none
    case light
    case solid
}

public enum WishSource: String, Codable, Equatable, Sendable {
    case manual
    case randomPrompt
    case backfill
    case imported
}

/// 一个逻辑日只有一个主愿望。起床、睡觉、做到和备注都属于该记录内的事件。
public struct WishEntry: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var logicalDate: String
    public var recordYear: Int
    public var createdAt: Date
    public var updatedAt: Date
    public var wishText: String
    public var moodPrimary: String?
    public var moodSecondary: String?
    public var promptID: String?
    public var source: WishSource
    public var isBackfilled: Bool
    public var backfilledAt: Date?
    public var fruitState: FruitState
    public var fruitUpdatedAt: Date?
    public var deletedAt: Date?

    /// 该片叶挂在当年的第几个叶位（1...365/366）。旧文档没有这个键时为 nil，读出来按首片空位补挂。
    public var slotIndex: Int?
    /// 用户手动改过几次叶位。
    public var slotChanges: Int

    public init(
        id: UUID = UUID(),
        logicalDate: String,
        recordYear: Int,
        createdAt: Date,
        updatedAt: Date,
        wishText: String,
        moodPrimary: String? = nil,
        moodSecondary: String? = nil,
        promptID: String? = nil,
        source: WishSource = .manual,
        isBackfilled: Bool = false,
        backfilledAt: Date? = nil,
        fruitState: FruitState = .none,
        fruitUpdatedAt: Date? = nil,
        deletedAt: Date? = nil,
        slotIndex: Int? = nil,
        slotChanges: Int = 0
    ) {
        self.id = id
        self.logicalDate = logicalDate
        self.recordYear = recordYear
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.wishText = wishText
        self.moodPrimary = moodPrimary
        self.moodSecondary = moodSecondary
        self.promptID = promptID
        self.source = source
        self.isBackfilled = isBackfilled
        self.backfilledAt = backfilledAt
        self.fruitState = fruitState
        self.fruitUpdatedAt = fruitUpdatedAt
        self.deletedAt = deletedAt
        self.slotIndex = slotIndex
        self.slotChanges = slotChanges
    }
}
