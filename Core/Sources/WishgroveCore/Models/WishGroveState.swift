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

    /// 未提交草稿，以逻辑日键（yyyy-MM-dd）为唯一键；不同日期可同时保留（R11）。
    public var drafts: [String: WishDraft]

    public init(
        schemaVersion: Int = 1,
        createdAt: Date,
        hasCompletedOnboarding: Bool = false,
        selectedSpeciesID: String? = Species.oak.rawValue,
        entries: [WishEntry] = [],
        events: [TimelineEvent] = [],
        presentedTransitionYears: [Int] = [],
        paperThemeID: String? = nil,
        drafts: [String: WishDraft] = [:]
    ) {
        self.schemaVersion = schemaVersion
        self.createdAt = createdAt
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.selectedSpeciesID = selectedSpeciesID
        self.entries = entries
        self.events = events
        self.presentedTransitionYears = presentedTransitionYears
        self.paperThemeID = paperThemeID
        self.drafts = drafts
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

    // 旧文档没有 drafts 键，解码必须容忍缺失。
    private enum CodingKeys: String, CodingKey {
        case schemaVersion, createdAt, hasCompletedOnboarding, selectedSpeciesID
        case entries, events, presentedTransitionYears, paperThemeID, drafts
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try c.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 1
        createdAt = try c.decode(Date.self, forKey: .createdAt)
        hasCompletedOnboarding = try c.decodeIfPresent(Bool.self, forKey: .hasCompletedOnboarding) ?? false
        selectedSpeciesID = try c.decodeIfPresent(String.self, forKey: .selectedSpeciesID)
        entries = try c.decodeIfPresent([WishEntry].self, forKey: .entries) ?? []
        events = try c.decodeIfPresent([TimelineEvent].self, forKey: .events) ?? []
        presentedTransitionYears = try c.decodeIfPresent([Int].self, forKey: .presentedTransitionYears) ?? []
        paperThemeID = try c.decodeIfPresent(String.self, forKey: .paperThemeID)
        drafts = try c.decodeIfPresent([String: WishDraft].self, forKey: .drafts) ?? [:]
    }
}
