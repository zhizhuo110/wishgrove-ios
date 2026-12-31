import Foundation

/// M1 的单一本地文档状态。后续若迁移到 SQLite/SwiftData，字段仍作为 JSON 导入导出契约。
public struct WishGroveState: Codable, Equatable, Sendable {
    public var schemaVersion: Int
    public var createdAt: Date
    public var hasCompletedOnboarding: Bool
    public var selectedSpeciesID: String?
    public var entries: [WishEntry]
    public var events: [TimelineEvent]
    public var presentedTransitionYears: [Int]

    /// 纸色偏好。旧文档没有这个键时解码为 nil，读出来即默认 Sage。
    public var paperThemeID: String?

    public init(
        schemaVersion: Int = 1,
        createdAt: Date,
        hasCompletedOnboarding: Bool = false,
        selectedSpeciesID: String? = Species.oak.rawValue,
        entries: [WishEntry] = [],
        events: [TimelineEvent] = [],
        presentedTransitionYears: [Int] = [],
        paperThemeID: String? = nil
    ) {
        self.schemaVersion = schemaVersion
        self.createdAt = createdAt
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.selectedSpeciesID = selectedSpeciesID
        self.entries = entries
        self.events = events
        self.presentedTransitionYears = presentedTransitionYears
        self.paperThemeID = paperThemeID
    }

    public var paperTheme: PaperTheme {
        PaperTheme(storedID: paperThemeID)
    }

    /// 已选树种。旧文档缺键或写了未知值时一律回落 Oak。
    public var species: Species {
        guard let selectedSpeciesID, let parsed = Species(rawValue: selectedSpeciesID) else {
            return .oak
        }
        return parsed
    }
}
