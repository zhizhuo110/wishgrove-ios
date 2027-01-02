import Foundation
import SwiftUI
import UserNotifications

/// F22：W2 四个提醒选项及其默认时间。`It varies` 不创建每日重复通知。
enum ReminderChoice: String, CaseIterable, Identifiable {
    case morning
    case endOfDay
    case beforeSleep
    case varies

    var id: String { rawValue }

    var title: String {
        switch self {
        case .morning: return "In the morning"
        case .endOfDay: return "At the end of the day"
        case .beforeSleep: return "Before sleep"
        case .varies: return "It varies"
        }
    }

    var time: ReminderTime? {
        switch self {
        case .morning: return ReminderTime(hour: 8, minute: 0)
        case .endOfDay: return ReminderTime(hour: 21, minute: 30)
        case .beforeSleep: return ReminderTime(hour: 22, minute: 30)
        case .varies: return nil
        }
    }

    var timeText: String? {
        guard let time else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "h:mm a"
        var components = DateComponents()
        components.hour = time.hour
        components.minute = time.minute
        guard let date = Calendar.current.date(from: components) else { return nil }
        return formatter.string(from: date)
    }
}

@MainActor
final class AppModel: ObservableObject {
    @Published var state: WishGroveState
    @Published var saveErrorMessage: String?
    @Published var paperErrorMessage: String?
    @Published var speciesErrorMessage: String?

    /// 仅本次查看用的纸色预览；不会写入文档，退出纸色页即丢弃。
    @Published var previewPaperTheme: PaperTheme?

    private let store = JSONWishStore()
    let calendar = Calendar.current

    init() {
        _state = Published(initialValue: store.load())
    }

    var currentYear: Int {
        RecordEngine.currentYear(in: state, calendar: calendar)
    }

    var recordedDays: Int {
        RecordEngine.recordedDayCount(year: currentYear, in: state)
    }

    var lifetimeDays: Int {
        RecordEngine.lifetimeRecordedDayCount(in: state)
    }

    /// R01 六档领域阶段；美术资源仍通过 `stage`（artStage）映射。
    var growthStage: GrowthStage {
        RecordEngine.growthStage(in: state, calendar: calendar)
    }

    var stage: TreeStage {
        growthStage.artStage
    }

    /// R05 首页计数：done 包含 come true。
    var fruitCounts: RecordEngine.FruitCounts {
        RecordEngine.fruitCounts(year: currentYear, in: state)
    }

    var species: Species {
        state.species
    }

    var unlockedSpecies: [Species] {
        RecordEngine.unlockedSpecies(in: state)
    }

    func isSpeciesUnlocked(_ species: Species) -> Bool {
        RecordEngine.isSpeciesUnlocked(species, in: state)
    }

    // MARK: - Onboarding (W1–W3)

    var hasCompletedOnboarding: Bool {
        state.appSettings.hasCompletedOnboarding
    }

    /// W1 选树：首启豁免未消耗时走一次性 API；异常（如旧档已消耗）回退常规校验。
    @discardableResult
    func chooseOnboardingSpecies(_ species: Species) -> Bool {
        do {
            if !state.speciesEntitlement.firstRunExemptionUsed {
                try RecordEngine.selectInitialSpecies(species, in: &state)
            } else {
                try RecordEngine.selectSpecies(species, in: &state)
            }
            try store.save(state)
            speciesErrorMessage = nil
            return true
        } catch {
            speciesErrorMessage = Self.userFacingMessage(for: error)
            print("Wishgrove onboarding species failed: \(error)")
            return false
        }
    }

    /// W2：保存选项；非 `It varies` 时请求一次系统通知权限并按默认时间排每日提醒。
    /// 拒绝权限不阻断进入 W3（U04），仅把通知开关落为 false。
    func enableReminder(_ choice: ReminderChoice) async {
        state.appSettings.reminderOption = choice.rawValue
        state.appSettings.reminderTime = choice.time

        guard choice != .varies, let time = choice.time else {
            state.appSettings.notificationEnabled = false
            persistState()
            return
        }

        do {
            let granted = try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound])
            state.appSettings.notificationEnabled = granted
            if granted {
                Self.scheduleDailyReminder(at: time)
            } else {
                UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
            }
        } catch {
            state.appSettings.notificationEnabled = false
            print("Wishgrove notification authorization failed: \(error)")
        }
        persistState()
    }

    /// W2 `Not now`：不请求权限、不排通知，直接进入 W3。
    func skipReminder() {
        state.appSettings.notificationEnabled = false
        persistState()
    }

    // MARK: - Reminder management (Settings)

    /// 当前是否应展示为开启：本地开关打开，且系统授权未被拒绝。
    var reminderEnabled: Bool {
        state.appSettings.notificationEnabled
    }

    /// F31：应用锁默认关闭；开关必须先通过系统认证，再由 UI 调用写入。
    var appLockEnabled: Bool {
        state.appSettings.appLockEnabled
    }

    func setAppLockEnabled(_ enabled: Bool) {
        state.appSettings.appLockEnabled = enabled
        persistState()
    }

    var reminderTime: ReminderTime? {
        state.appSettings.reminderTime
    }

    /// 设置页展示的提醒时间文案，如 `9:30 PM`；关闭或无时间时为 nil。
    var reminderTimeText: String? {
        guard let time = state.appSettings.reminderTime else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "h:mm a"
        var components = DateComponents()
        components.hour = time.hour
        components.minute = time.minute
        guard let date = calendar.date(from: components) else { return nil }
        return formatter.string(from: date)
    }

    /// 当前选中的预设；自定义时间或 W2 的 varies 无法映射时为 nil。
    var reminderPreset: ReminderChoice? {
        guard let raw = state.appSettings.reminderOption else { return nil }
        return ReminderChoice(rawValue: raw)
    }

    /// 设置页主开关。开启时若从未选过时间，默认 endOfDay（21:30）。
    /// 返回系统是否授权；被拒绝时调用方展示去系统设置开启的提示。
    @discardableResult
    func setReminderEnabled(_ enabled: Bool) async -> Bool {
        guard enabled else {
            state.appSettings.notificationEnabled = false
            UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
            persistState()
            return true
        }

        if state.appSettings.reminderTime == nil {
            state.appSettings.reminderOption = ReminderChoice.endOfDay.rawValue
            state.appSettings.reminderTime = ReminderChoice.endOfDay.time
        }

        do {
            let granted = try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound])
            state.appSettings.notificationEnabled = granted
            if granted, let time = state.appSettings.reminderTime {
                Self.scheduleDailyReminder(at: time)
            } else if !granted {
                UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
            }
            persistState()
            return granted
        } catch {
            state.appSettings.notificationEnabled = false
            persistState()
            print("Wishgrove reminder enable failed: \(error)")
            return false
        }
    }

    /// 切换预设时间；若提醒开着则立即重排。
    func selectReminderPreset(_ choice: ReminderChoice) {
        guard choice != .varies, let time = choice.time else { return }
        state.appSettings.reminderOption = choice.rawValue
        state.appSettings.reminderTime = time
        if state.appSettings.notificationEnabled {
            Self.scheduleDailyReminder(at: time)
        }
        persistState()
    }

    /// 自定义时间（UIDatePicker 绑定）；标记为 custom，开启时重排。
    func updateReminderTime(hour: Int, minute: Int) {
        let time = ReminderTime(hour: hour, minute: minute)
        state.appSettings.reminderTime = time
        state.appSettings.reminderOption = "custom"
        if state.appSettings.notificationEnabled {
            Self.scheduleDailyReminder(at: time)
        }
        persistState()
    }

    /// 进入提醒设置时与系统授权状态对齐：用户在系统设置里关掉后，本地不再显示开启。
    func refreshNotificationAuthorization() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        let authorized = settings.authorizationStatus == .authorized
        if state.appSettings.notificationEnabled != authorized {
            state.appSettings.notificationEnabled = authorized
            if !authorized {
                UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
            }
            persistState()
        }
    }

    func completeOnboarding() {
        state.appSettings.hasCompletedOnboarding = true
        persistState()
    }

    /// W3 进入时恢复当日草稿（R11）；已有记录则以记录正文为准。
    func draftText(for key: String) -> String {
        if let existing = RecordEngine.activeEntry(on: key, in: state) { return existing.wishText }
        return RecordEngine.draft(for: key, in: state)?.text ?? ""
    }

    func draftMood(for key: String) -> String {
        RecordEngine.activeEntry(on: key, in: state)?.moodPrimary
            ?? RecordEngine.draft(for: key, in: state)?.moodPrimary
            ?? "Okay"
    }

    /// 输入过程中暂存草稿；已有正式记录的日期不写草稿，避免取消编辑时制造覆盖副本。
    func saveDraft(text: String, mood: String, for key: String) {
        guard RecordEngine.activeEntry(on: key, in: state) == nil else { return }
        RecordEngine.saveDraft(
            logicalDate: key,
            text: text,
            moodPrimary: mood,
            now: Date(),
            state: &state
        )
        persistState()
    }

    @discardableResult
    func saveFirstWish(_ text: String, mood: String) -> Bool {
        saveWish(text, moodPrimary: mood)
    }

    // MARK: - Calendar strip / backfill

    /// 当前记录年的全部逻辑日键（平年 365、闰年 366），按时间顺序。
    var yearDayKeys: [String] {
        let year = currentYear
        let total = WishDayCalendar.daysInRecordYear(year, calendar: calendar)
        var components = DateComponents(year: year, month: 1, day: 1)
        guard let janFirst = calendar.date(from: components) else { return [] }
        return (0..<total).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: janFirst) else { return nil }
            return WishDayCalendar.dayKey(for: day, calendar: calendar)
        }
    }

    func entry(on key: String) -> WishEntry? {
        RecordEngine.activeEntry(on: key, in: state)
    }

    func canBackfill(key: String) -> Bool {
        WishDayCalendar.canBackfill(dayKey: key, now: Date(), calendar: calendar)
    }

    func isFutureDay(key: String) -> Bool {
        WishDayCalendar.isFutureLogicalDay(key, now: Date(), calendar: calendar)
    }

    /// R02/U09：D−7...D−1 的选择列表；已填日用于查看，不重复进入写入。
    struct BackfillDay: Identifiable, Equatable {
        let key: String
        let date: Date
        let entryID: UUID?
        let isBackfilled: Bool

        var id: String { key }
        var isFilled: Bool { entryID != nil }
    }

    var backfillDays: [BackfillDay] {
        WishDayCalendar.backfillRange(now: Date(), calendar: calendar).map { key in
            let entry = entry(on: key)
            return BackfillDay(
                key: key,
                date: WishDayCalendar.noonDate(from: key, calendar: calendar) ?? Date(),
                entryID: entry?.id,
                isBackfilled: entry?.isBackfilled ?? false
            )
        }
    }

    private func persistState() {
        do {
            try store.save(state)
        } catch {
            saveErrorMessage = "Couldn't save on this device. Please try again."
            print("Wishgrove persist failed: \(error)")
        }
    }

    private static func scheduleDailyReminder(at time: ReminderTime) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()

        let content = UNMutableNotificationContent()
        content.title = "Wishgrove"
        content.body = "A quiet moment to hang today's leaf."

        var components = DateComponents()
        components.hour = time.hour
        components.minute = time.minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(
            identifier: "wishgrove.dailyReminder",
            content: content,
            trigger: trigger
        )
        center.add(request) { error in
            if let error {
                print("Wishgrove schedule reminder failed: \(error)")
            }
        }
    }

    var todayKey: String {
        WishDayCalendar.dayKey(for: Date(), calendar: calendar)
    }

    var todayDate: Date {
        WishDayCalendar.noonDate(from: todayKey, calendar: calendar) ?? Date()
    }

    var todayEntry: WishEntry? {
        RecordEngine.activeEntry(on: todayKey, in: state)
    }

    // MARK: - Leaves on slots

    /// 当年已落位的叶：叶位序号 + 是否今天。
    struct HangingLeaf: Identifiable {
        let id: UUID
        let slot: Int
        let logicalDate: String
        let isToday: Bool
        let isBackfilled: Bool
    }

    var currentYearSlots: [HangingLeaf] {
        let year = currentYear
        return state.entries
            .filter { $0.recordYear == year && $0.deletedAt == nil }
            .compactMap { entry in
                guard let slot = entry.slotIndex else { return nil }
                return HangingLeaf(
                    id: entry.id,
                    slot: slot,
                    logicalDate: entry.logicalDate,
                    isToday: entry.logicalDate == todayKey,
                    isBackfilled: entry.isBackfilled
                )
            }
            .sorted { $0.slot < $1.slot }
    }

    var occupiedLeafCount: Int {
        currentYearSlots.count
    }

    var recommendedSlot: Int? {
        RecordEngine.firstFreeSlot(recordYear: currentYear, in: state)
    }

    var freeSlotCount: Int {
        RecordEngine.freeSlotCount(recordYear: currentYear, in: state)
    }

    var yearDayCount: Int {
        LeafSlotRules.dayCount(forRecordYear: currentYear, calendar: calendar)
    }

    @discardableResult
    func moveLeaf(entryID: UUID, to slot: Int) -> Bool {
        do {
            try RecordEngine.assignSlot(slot, to: entryID, state: &state)
            try store.save(state)
            saveErrorMessage = nil
            return true
        } catch {
            saveErrorMessage = Self.userFacingMessage(for: error)
            return false
        }
    }

    /// U10：清空本机全部愿望、事件、草稿、设置与权益缓存，并回到首启。
    /// StoreKit 购买真相由系统/ProStore 保留；这里不删除 App Store 交易。
    @discardableResult
    func deleteAllData() -> Bool {
        do {
            try store.deleteAllData()

            let center = UNUserNotificationCenter.current()
            center.removeAllPendingNotificationRequests()
            center.removeAllDeliveredNotifications()

            state = WishGroveState(createdAt: Date())
            previewPaperTheme = nil
            saveErrorMessage = nil
            paperErrorMessage = nil
            speciesErrorMessage = nil
            return true
        } catch {
            saveErrorMessage = "Couldn't delete everything. Your data is still on this device."
            print("Wishgrove delete all data failed: \(error)")
            return false
        }
    }

    // MARK: - JSON export

    /// 生成可通过系统分享面板保存的 JSON 备份文件。
    func makeExportFileURL(now: Date = Date()) throws -> URL {
        let data = try store.exportPackageData(from: state, exportedAt: now)

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd-HHmmss"
        let filename = "wishgrove-backup-\(formatter.string(from: now)).json"

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(filename, isDirectory: false)
        try data.write(to: url, options: [.atomic])
        return url
    }

    // MARK: - Paper theme

    var paperTheme: PaperTheme {
        state.paperTheme
    }

    /// 屏幕上实际绘制的纸色：预览优先，其次用户已保存的选择。
    var displayedPaperTheme: PaperTheme {
        previewPaperTheme ?? state.paperTheme
    }

    var isProEntitled: Bool {
        ProEntitlement.isEntitled || (state.appSettings.proEntitlementCache?.isPro ?? false)
    }

    /// StoreKit 刷新后把最近权益状态镜像进 JSON 设置；StoreKit 仍是最终真相。
    func syncProEntitlementCache(
        isPro: Bool,
        productID: String?,
        expirationDate: Date?,
        validatedAt: Date = Date()
    ) {
        let next = ProEntitlementCache(
            isPro: isPro,
            activeProductID: productID,
            expirationDate: expirationDate,
            lastValidatedAt: validatedAt
        )
        guard state.appSettings.proEntitlementCache != next else { return }
        state.appSettings.proEntitlementCache = next
        persistState()
    }

    func canKeep(_ theme: PaperTheme) -> Bool {
        !theme.requiresPro || isProEntitled
    }

    /// 保存纸色。Pro 纸色在未解锁时直接拒绝，不落盘，只允许预览。
    @discardableResult
    func keepPaperTheme(_ theme: PaperTheme) -> Bool {
        guard canKeep(theme) else {
            paperErrorMessage = "\(theme.displayName) is a Pro paper theme."
            return false
        }

        let previousID = state.paperThemeID
        state.paperThemeID = theme.rawValue
        do {
            try store.save(state)
            previewPaperTheme = nil
            paperErrorMessage = nil
            return true
        } catch {
            state.paperThemeID = previousID
            paperErrorMessage = "Couldn't save the paper on this device. Please try again."
            print("Wishgrove paper save failed: \(error)")
            return false
        }
    }

    func startPaperPreview(_ theme: PaperTheme) {
        previewPaperTheme = theme
        paperErrorMessage = nil
    }

    func clearPaperPreview() {
        previewPaperTheme = nil
    }

    // MARK: - Species

    /// 换树种只改形态；未解锁的树种直接拒绝并给出所需天数，不落盘。
    @discardableResult
    func selectSpecies(_ species: Species) -> Bool {
        guard isSpeciesUnlocked(species) else {
            speciesErrorMessage = "Unlocks at \(species.requiredLifetimeDays) recorded days."
            return false
        }

        let previousID = state.selectedSpeciesID
        do {
            try RecordEngine.selectSpecies(species, in: &state)
            try store.save(state)
            speciesErrorMessage = nil
            return true
        } catch {
            state.selectedSpeciesID = previousID
            speciesErrorMessage = "Couldn't change the tree on this device. Please try again."
            print("Wishgrove species save failed: \(error)")
            return false
        }
    }

    @discardableResult
    func saveWish(
        _ text: String,
        moodPrimary: String? = nil,
        completionMode: CompletionMode? = nil,
        logicalDate: String? = nil
    ) -> Bool {
        let targetKey = logicalDate ?? todayKey
        let existing = RecordEngine.activeEntry(on: targetKey, in: state)
        do {
            _ = try RecordEngine.saveWish(
                text: text,
                moodPrimary: moodPrimary ?? existing?.moodPrimary,
                moodSecondary: existing?.moodSecondary,
                promptID: existing?.promptID,
                logicalDate: logicalDate,
                completionMode: completionMode ?? existing?.completionMode,
                now: Date(),
                calendar: calendar,
                state: &state
            )
            try store.save(state)
            saveErrorMessage = nil
            return true
        } catch {
            saveErrorMessage = Self.userFacingMessage(for: error)
            print("Wishgrove save failed: \(error)")
            return false
        }
    }

    // MARK: - Fruit (Done / It happened)

    /// F07：none/light→solid、none→light；solid 不可回退；补记记录由 Core 拒绝发果。
    @discardableResult
    func setFruit(_ fruit: FruitState, for entryID: UUID) -> Bool {
        do {
            try RecordEngine.setFruit(fruit, entryID: entryID, state: &state)
            try store.save(state)
            saveErrorMessage = nil
            return true
        } catch {
            saveErrorMessage = Self.userFacingMessage(for: error)
            print("Wishgrove fruit update failed: \(error)")
            return false
        }
    }

    /// U10：软删除单条叶、其果状态与时间轴事件；槽位由查询/分配逻辑自动释放。
    @discardableResult
    func deleteEntry(_ entryID: UUID) -> Bool {
        do {
            try RecordEngine.deleteEntry(id: entryID, state: &state)
            try store.save(state)
            saveErrorMessage = nil
            return true
        } catch {
            saveErrorMessage = Self.userFacingMessage(for: error)
            print("Wishgrove delete entry failed: \(error)")
            return false
        }
    }

    private static func userFacingMessage(for error: Error) -> String {
        guard let recordError = error as? RecordError else {
            return "Couldn't save on this device. Please try again."
        }

        switch recordError {
        case .emptyWishText:
            return "Write a few words before hanging this leaf."
        case .futureDateNotWritable:
            return "You can't write a future day yet."
        case .backfillWindowExpired:
            return "That day is outside the 7-day backfill window."
        case .entryNotFound, .entryAlreadyDeleted:
            return "This entry is no longer available."
        case .backfilledEntriesDoNotGrantFruit:
            return "Backfilled days count as leaves, but don't grant fruit."
        case .speciesLocked:
            return "That tree isn't unlocked yet."
        case .slotOutOfRange:
            return "That leaf spot isn't on this year's tree."
        case .slotOccupied:
            return "A leaf is already there. Pick an empty spot."
        case .slotChangeLimitReached:
            return "This leaf has already been moved once."
        case .fruitTransitionInvalid:
            return "This fruit can't be changed after it's set."
        case .firstRunExemptionAlreadyUsed:
            return "The first tree choice can only be changed during onboarding."
        }
    }
}
