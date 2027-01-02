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

    /// R11：完成操作模式；旧文档缺键时为 `.doneAvailable`。
    public var completionMode: CompletionMode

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
        slotChanges: Int = 0,
        completionMode: CompletionMode = .doneAvailable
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
        self.completionMode = completionMode
    }
}

// 旧文档没有 slotIndex / slotChanges 两个键，解码必须容忍缺失，否则升级后读不出存档。
extension WishEntry {
    private enum LegacyKeys: String, CodingKey {
        case id, logicalDate, recordYear, createdAt, updatedAt, wishText
        case moodPrimary, moodSecondary, promptID, source, isBackfilled, backfilledAt
        case fruitState, fruitUpdatedAt, deletedAt, slotIndex, slotChanges, completionMode
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: LegacyKeys.self)
        self.init(
            id: try c.decode(UUID.self, forKey: .id),
            logicalDate: try c.decode(String.self, forKey: .logicalDate),
            recordYear: try c.decode(Int.self, forKey: .recordYear),
            createdAt: try c.decode(Date.self, forKey: .createdAt),
            updatedAt: try c.decode(Date.self, forKey: .updatedAt),
            wishText: try c.decode(String.self, forKey: .wishText),
            moodPrimary: try c.decodeIfPresent(String.self, forKey: .moodPrimary),
            moodSecondary: try c.decodeIfPresent(String.self, forKey: .moodSecondary),
            promptID: try c.decodeIfPresent(String.self, forKey: .promptID),
            source: try c.decode(WishSource.self, forKey: .source),
            isBackfilled: try c.decode(Bool.self, forKey: .isBackfilled),
            backfilledAt: try c.decodeIfPresent(Date.self, forKey: .backfilledAt),
            fruitState: try c.decode(FruitState.self, forKey: .fruitState),
            fruitUpdatedAt: try c.decodeIfPresent(Date.self, forKey: .fruitUpdatedAt),
            deletedAt: try c.decodeIfPresent(Date.self, forKey: .deletedAt),
            slotIndex: try c.decodeIfPresent(Int.self, forKey: .slotIndex),
            slotChanges: try c.decodeIfPresent(Int.self, forKey: .slotChanges) ?? 0,
            completionMode: try c.decodeIfPresent(CompletionMode.self, forKey: .completionMode) ?? .doneAvailable
        )
    }
}
