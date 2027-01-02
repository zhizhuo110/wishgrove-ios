import Foundation

/// M1 的单一本地文档状态。后续若迁移到 SQLite/SwiftData，字段仍作为 JSON 导入导出契约。
public struct WishGroveState: Codable, Equatable, Sendable {
    public var schemaVersion: Int
    public var createdAt: Date
    public var entries: [WishEntry]
    public var events: [TimelineEvent]
    public var presentedTransitionYears: [Int]

    /// R10：全局设置与树种权益。
    public var appSettings: AppSettings
    public var speciesEntitlement: SpeciesEntitlement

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
        drafts: [String: WishDraft] = [:],
        appSettings: AppSettings? = nil,
        speciesEntitlement: SpeciesEntitlement? = nil
    ) {
        self.schemaVersion = schemaVersion
        self.createdAt = createdAt
        self.entries = entries
        self.events = events
        self.presentedTransitionYears = presentedTransitionYears
        self.drafts = drafts

        if var settings = appSettings {
            // 显式传入嵌套模型时以它为准；兼容旧的扁平初始化参数。
            if paperThemeID != nil { settings.selectedPaperID = paperThemeID }
            if hasCompletedOnboarding { settings.hasCompletedOnboarding = true }
            self.appSettings = settings
        } else {
            self.appSettings = AppSettings(
                selectedPaperID: paperThemeID,
                hasCompletedOnboarding: hasCompletedOnboarding
            )
        }

        if var entitlement = speciesEntitlement {
            if selectedSpeciesID != nil { entitlement.selectedSpeciesID = selectedSpeciesID }
            self.speciesEntitlement = entitlement
        } else {
            self.speciesEntitlement = SpeciesEntitlement(selectedSpeciesID: selectedSpeciesID)
        }
    }

    // MARK: - 兼容旧调用的扁平访问器

    public var hasCompletedOnboarding: Bool {
        get { appSettings.hasCompletedOnboarding }
        set { appSettings.hasCompletedOnboarding = newValue }
    }

    /// 纸色偏好。旧文档没有这个键时为 nil，读出来即默认 Sage。
    public var paperThemeID: String? {
        get { appSettings.selectedPaperID }
        set { appSettings.selectedPaperID = newValue }
    }

    public var selectedSpeciesID: String? {
        get { speciesEntitlement.selectedSpeciesID }
        set { speciesEntitlement.selectedSpeciesID = newValue }
    }

    public var paperTheme: PaperTheme {
        PaperTheme(storedID: appSettings.selectedPaperID)
    }

    /// 已选树种。旧文档缺键或写了未知值时一律回落 Oak。
    public var species: Species {
        guard let selectedSpeciesID, let parsed = Species(rawValue: selectedSpeciesID) else {
            return .oak
        }
        return parsed
    }

    // MARK: - Codable（含 v9.32 之前扁平字段迁移）

    private enum CodingKeys: String, CodingKey {
        case schemaVersion, createdAt, entries, events, presentedTransitionYears, drafts
        case appSettings, speciesEntitlement
    }

    /// v9.32 之前的扁平键，仅用于解码迁移，不参与编码。
    private enum LegacyCodingKeys: String, CodingKey {
        case hasCompletedOnboarding, selectedSpeciesID, paperThemeID
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let legacy = try decoder.container(keyedBy: LegacyCodingKeys.self)
        schemaVersion = try c.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 1
        createdAt = try c.decode(Date.self, forKey: .createdAt)
        entries = try c.decodeIfPresent([WishEntry].self, forKey: .entries) ?? []
        events = try c.decodeIfPresent([TimelineEvent].self, forKey: .events) ?? []
        presentedTransitionYears = try c.decodeIfPresent([Int].self, forKey: .presentedTransitionYears) ?? []
        drafts = try c.decodeIfPresent([String: WishDraft].self, forKey: .drafts) ?? [:]

        let legacyOnboarding = try legacy.decodeIfPresent(Bool.self, forKey: .hasCompletedOnboarding)
        let legacyPaper = try legacy.decodeIfPresent(String.self, forKey: .paperThemeID)
        let legacySpecies = try legacy.decodeIfPresent(String.self, forKey: .selectedSpeciesID)

        if var settings = try c.decodeIfPresent(AppSettings.self, forKey: .appSettings) {
            // 新结构为准；仅在嵌套字段为默认空时用旧扁平键补底（正常不会同时出现）。
            if settings.selectedPaperID == nil { settings.selectedPaperID = legacyPaper }
            if !settings.hasCompletedOnboarding, let legacyOnboarding {
                settings.hasCompletedOnboarding = legacyOnboarding
            }
            appSettings = settings
        } else {
            appSettings = AppSettings(
                selectedPaperID: legacyPaper,
                hasCompletedOnboarding: legacyOnboarding ?? false
            )
        }

        if var entitlement = try c.decodeIfPresent(SpeciesEntitlement.self, forKey: .speciesEntitlement) {
            if entitlement.selectedSpeciesID == nil {
                entitlement.selectedSpeciesID = legacySpecies
            }
            speciesEntitlement = entitlement
        } else {
            speciesEntitlement = SpeciesEntitlement(selectedSpeciesID: legacySpecies)
        }
    }
}
