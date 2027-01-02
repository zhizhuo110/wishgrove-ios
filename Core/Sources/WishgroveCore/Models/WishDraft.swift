import Foundation

/// 未提交的写叶草稿。以 `logicalDate` 为唯一键，不同日期的草稿各自保留（R11）。
public struct WishDraft: Codable, Equatable, Sendable {
    public var logicalDate: String
    public var text: String
    public var moodPrimary: String?
    public var moodSecondary: String?
    public var promptID: String?
    public var updatedAt: Date

    public init(
        logicalDate: String,
        text: String,
        moodPrimary: String? = nil,
        moodSecondary: String? = nil,
        promptID: String? = nil,
        updatedAt: Date
    ) {
        self.logicalDate = logicalDate
        self.text = text
        self.moodPrimary = moodPrimary
        self.moodSecondary = moodSecondary
        self.promptID = promptID
        self.updatedAt = updatedAt
    }
}
