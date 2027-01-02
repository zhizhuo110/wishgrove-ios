import Foundation

/// R10：全局应用设置。默认值例外见 R06——
/// `lastYearTodayEnabled` 默认 true；通知、应用锁、iCloud、天气等均默认关闭。
public struct AppSettings: Codable, Equatable, Sendable {
    /// 外观模式：跟随系统 / 浅色纸 / 深色纸。
    public var appearance: AppearanceMode

    public var notificationEnabled: Bool
    /// 每日提醒时间（本地时、分）；未开启通知时也可保留用户上次选择。
    public var reminderTime: ReminderTime?
    /// 提醒选项（如每日 / 仅工作日）；M1 未细化时可为 nil。
    public var reminderOption: String?

    public var appLockEnabled: Bool
    public var lastYearTodayEnabled: Bool
    public var iCloudSyncEnabled: Bool
    public var weatherEnabled: Bool

    /// 当前纸色 ID；与旧字段 `paperThemeID` 对应。
    public var selectedPaperID: String?

    /// StoreKit 权益的本地缓存（只读缓存，真相以 StoreKit / 服务端为准）。
    public var proEntitlementCache: ProEntitlementCache?

    public var hasCompletedOnboarding: Bool
    public var onboardingSpeciesID: String?

    public init(
        appearance: AppearanceMode = .system,
        notificationEnabled: Bool = false,
        reminderTime: ReminderTime? = nil,
        reminderOption: String? = nil,
        appLockEnabled: Bool = false,
        lastYearTodayEnabled: Bool = true,
        iCloudSyncEnabled: Bool = false,
        weatherEnabled: Bool = false,
        selectedPaperID: String? = nil,
        proEntitlementCache: ProEntitlementCache? = nil,
        hasCompletedOnboarding: Bool = false,
        onboardingSpeciesID: String? = nil
    ) {
        self.appearance = appearance
        self.notificationEnabled = notificationEnabled
        self.reminderTime = reminderTime
        self.reminderOption = reminderOption
        self.appLockEnabled = appLockEnabled
        self.lastYearTodayEnabled = lastYearTodayEnabled
        self.iCloudSyncEnabled = iCloudSyncEnabled
        self.weatherEnabled = weatherEnabled
        self.selectedPaperID = selectedPaperID
        self.proEntitlementCache = proEntitlementCache
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.onboardingSpeciesID = onboardingSpeciesID
    }
}

public enum AppearanceMode: String, Codable, Equatable, Sendable, CaseIterable {
    case system
    case light
    case dark
}

/// 不依赖 Calendar/Date 编码细节的“一天中的时刻”。
public struct ReminderTime: Codable, Equatable, Sendable {
    public var hour: Int
    public var minute: Int

    public init(hour: Int, minute: Int) {
        self.hour = hour
        self.minute = minute
    }
}

/// Pro 权益缓存。M1 价格与购买真相来自 StoreKit，这里只保存最近一次已知状态用于离线展示。
public struct ProEntitlementCache: Codable, Equatable, Sendable {
    public var isPro: Bool
    public var activeProductID: String?
    public var expirationDate: Date?
    public var lastValidatedAt: Date?

    public init(
        isPro: Bool = false,
        activeProductID: String? = nil,
        expirationDate: Date? = nil,
        lastValidatedAt: Date? = nil
    ) {
        self.isPro = isPro
        self.activeProductID = activeProductID
        self.expirationDate = expirationDate
        self.lastValidatedAt = lastValidatedAt
    }
}
