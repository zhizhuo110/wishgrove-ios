import Foundation

public enum RecordError: Error, Equatable {
    case emptyWishText
    case futureDateNotWritable
    case backfillWindowExpired
    case entryNotFound
    case entryAlreadyDeleted
    case backfilledEntriesDoNotGrantFruit
    case speciesLocked
    case slotOutOfRange
    case slotOccupied
    case slotChangeLimitReached
    case fruitTransitionInvalid
    case firstRunExemptionAlreadyUsed
}

/// 所有计数、写入、补记、删除、果状态和时间轴事件的唯一领域入口。
public enum RecordEngine {
    // MARK: - Queries

    public static func activeEntry(on logicalDate: String, in state: WishGroveState) -> WishEntry? {
        state.entries.first { $0.logicalDate == logicalDate && $0.deletedAt == nil }
    }

    public static func recordedDayCount(year: Int, in state: WishGroveState) -> Int {
        let dates = state.entries.compactMap { entry -> String? in
            guard entry.recordYear == year,
                  entry.deletedAt == nil,
                  !entry.wishText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            else { return nil }
            return entry.logicalDate
        }
        return Set(dates).count
    }

    public static func lifetimeRecordedDayCount(in state: WishGroveState) -> Int {
        let years = Set(state.entries.filter { $0.deletedAt == nil }.map(\.recordYear))
        return years.reduce(0) { $0 + recordedDayCount(year: $1, in: state) }
    }

    public static func currentYear(in state: WishGroveState, now: Date = Date(), calendar: Calendar = .current) -> Int {
        WishDayCalendar.recordYear(for: now, calendar: calendar)
    }

    /// R05 果计数：`done` 包含已成真，因此 `doneCount >= comeTrueCount`。
    public struct FruitCounts: Equatable, Sendable {
        /// 浅金果（已完成但未标记成真）。
        public var lightFruitCount: Int
        /// 实心果（已成真）。
        public var solidFruitCount: Int

        public init(lightFruitCount: Int = 0, solidFruitCount: Int = 0) {
            self.lightFruitCount = lightFruitCount
            self.solidFruitCount = solidFruitCount
        }

        /// 已完成 = 浅金果 + 实心果。
        public var doneCount: Int { lightFruitCount + solidFruitCount }
        /// 已成真 = 实心果。
        public var comeTrueCount: Int { solidFruitCount }
    }

    /// 统计某年（或全部年份）未删除记录的果状态。
    public static func fruitCounts(year: Int? = nil, in state: WishGroveState) -> FruitCounts {
        var light = 0
        var solid = 0
        for entry in state.entries {
            guard entry.deletedAt == nil,
                  year == nil || entry.recordYear == year
            else { continue }
            switch entry.fruitState {
            case .light: light += 1
            case .solid: solid += 1
            case .none: break
            }
        }
        return FruitCounts(lightFruitCount: light, solidFruitCount: solid)
    }

    /// v9.31 R01 的领域阶段（含闰年与 full）。
    public static func growthStage(in state: WishGroveState, now: Date = Date(), calendar: Calendar = .current) -> GrowthStage {
        let year = currentYear(in: state, now: now, calendar: calendar)
        let days = recordedDayCount(year: year, in: state)
        return GrowthStage.stage(
            recordedDays: days,
            daysInYear: WishDayCalendar.daysInRecordYear(year, calendar: calendar)
        )
    }

    /// 美术资源档；UI 素材映射用，领域判断请用 `growthStage`。
    public static func currentStage(in state: WishGroveState, now: Date = Date(), calendar: Calendar = .current) -> TreeStage {
        growthStage(in: state, now: now, calendar: calendar).artStage
    }

    public static func activeEvents(for entryID: UUID, in state: WishGroveState) -> [TimelineEvent] {
        state.events
            .filter { $0.entryID == entryID && $0.deletedAt == nil }
            .sorted { $0.occurredAt < $1.occurredAt }
    }

    // MARK: - Write / edit / backfill

    /// 写入当天愿望，或补写最近 7 个逻辑日。同一天重复调用是编辑，不增加计数。
    @discardableResult
    public static func saveWish(
        text rawText: String,
        moodPrimary: String? = nil,
        moodSecondary: String? = nil,
        promptID: String? = nil,
        logicalDate requestedDate: String? = nil,
        completionMode: CompletionMode? = nil,
        now: Date = Date(),
        calendar: Calendar = .current,
        state: inout WishGroveState
    ) throws -> WishEntry {
        let text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw RecordError.emptyWishText }

        let currentKey = WishDayCalendar.dayKey(for: now, calendar: calendar)
        let targetKey = requestedDate ?? currentKey

        if WishDayCalendar.isFutureLogicalDay(targetKey, now: now, calendar: calendar) {
            throw RecordError.futureDateNotWritable
        }

        let isSameDay = targetKey == currentKey
        let canBackfill = WishDayCalendar.canBackfill(dayKey: targetKey, now: now, calendar: calendar)
        guard isSameDay || canBackfill else {
            throw RecordError.backfillWindowExpired
        }

        let recordYear = year(fromDayKey: targetKey)
        let source: WishSource = isSameDay ? (promptID == nil ? .manual : .randomPrompt) : .backfill

        if let index = state.entries.firstIndex(where: {
            $0.logicalDate == targetKey && $0.deletedAt == nil
        }) {
            var entry = state.entries[index]
            entry.wishText = text
            entry.moodPrimary = moodPrimary
            entry.moodSecondary = moodSecondary
            entry.promptID = promptID ?? entry.promptID
            if let completionMode {
                entry.completionMode = completionMode
            }
            entry.updatedAt = now
            state.entries[index] = entry
            state.drafts[targetKey] = nil
            return entry
        }

        let entry = WishEntry(
            logicalDate: targetKey,
            recordYear: recordYear,
            createdAt: now,
            updatedAt: now,
            wishText: text,
            moodPrimary: moodPrimary,
            moodSecondary: moodSecondary,
            promptID: promptID,
            source: source,
            isBackfilled: !isSameDay,
            backfilledAt: isSameDay ? nil : now,
            fruitState: .none,
            slotIndex: nil,
            completionMode: completionMode ?? .doneAvailable
        )
        var newEntry = entry
        newEntry.slotIndex = firstFreeSlot(recordYear: recordYear, in: state)
        state.entries.append(newEntry)
        state.drafts[targetKey] = nil
        return newEntry
    }

    // MARK: - Drafts

    /// 读取某个逻辑日的草稿。
    public static func draft(for logicalDate: String, in state: WishGroveState) -> WishDraft? {
        state.drafts[logicalDate]
    }

    /// 保存草稿（H3：写一半退出/崩溃后可恢复）。内容与心情全空时等价于删除草稿。
    @discardableResult
    public static func saveDraft(
        logicalDate: String,
        text: String,
        moodPrimary: String? = nil,
        moodSecondary: String? = nil,
        promptID: String? = nil,
        now: Date = Date(),
        state: inout WishGroveState
    ) -> WishDraft? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty || moodPrimary != nil || moodSecondary != nil || promptID != nil else {
            state.drafts[logicalDate] = nil
            return nil
        }
        let draft = WishDraft(
            logicalDate: logicalDate,
            text: text,
            moodPrimary: moodPrimary,
            moodSecondary: moodSecondary,
            promptID: promptID,
            updatedAt: now
        )
        state.drafts[logicalDate] = draft
        return draft
    }

    /// 用户主动放弃草稿时清除。
    public static func clearDraft(logicalDate: String, state: inout WishGroveState) {
        state.drafts[logicalDate] = nil
    }

    // MARK: - Leaf slots

    /// 当年已被挂叶占用的叶位。
    public static func occupiedSlots(recordYear: Int, in state: WishGroveState) -> Set<Int> {
        Set(
            state.entries
                .filter { $0.recordYear == recordYear && $0.deletedAt == nil }
                .compactMap { $0.slotIndex }
        )
    }

    /// 首片空位。界面上的“推荐位”直接用它，保证写上就有一片叶挂上去。
    public static func firstFreeSlot(recordYear: Int, in state: WishGroveState) -> Int? {
        let taken = occupiedSlots(recordYear: recordYear, in: state)
        return LeafSlotRules.slotRange(forRecordYear: recordYear).first { !taken.contains($0) }
    }

    public static func freeSlotCount(recordYear: Int, in state: WishGroveState) -> Int {
        LeafSlotRules.dayCount(forRecordYear: recordYear) - occupiedSlots(recordYear: recordYear, in: state).count
    }

    /// 用户自己挑叶位，或改一次位置。改位不改变记录日、不改变计数。
    @discardableResult
    public static func assignSlot(
        _ slot: Int,
        to entryID: UUID,
        now: Date = Date(),
        state: inout WishGroveState
    ) throws -> WishEntry {
        guard let index = state.entries.firstIndex(where: { $0.id == entryID }) else {
            throw RecordError.entryNotFound
        }
        guard state.entries[index].deletedAt == nil else {
            throw RecordError.entryAlreadyDeleted
        }

        var entry = state.entries[index]
        guard LeafSlotRules.isValidSlot(slot, forRecordYear: entry.recordYear) else {
            throw RecordError.slotOutOfRange
        }
        if entry.slotIndex == slot {
            return entry
        }
        if occupiedSlots(recordYear: entry.recordYear, in: state)
            .subtracting([entry.slotIndex].compactMap { $0 })
            .contains(slot)
        {
            throw RecordError.slotOccupied
        }
        if entry.slotChanges >= LeafSlotRules.maxSlotChanges {
            throw RecordError.slotChangeLimitReached
        }

        entry.slotIndex = slot
        entry.slotChanges += 1
        entry.updatedAt = now
        state.entries[index] = entry
        return entry
    }

    /// 显式删除会软删除愿望及其时间轴事件，并由查询/计数重新派生。
    public static func deleteEntry(
        id: UUID,
        now: Date = Date(),
        state: inout WishGroveState
    ) throws {
        guard let index = state.entries.firstIndex(where: { $0.id == id }) else {
            throw RecordError.entryNotFound
        }
        guard state.entries[index].deletedAt == nil else {
            throw RecordError.entryAlreadyDeleted
        }

        state.entries[index].deletedAt = now
        state.entries[index].updatedAt = now

        for eventIndex in state.events.indices where state.events[eventIndex].entryID == id {
            if state.events[eventIndex].deletedAt == nil {
                state.events[eventIndex].deletedAt = now
                state.events[eventIndex].updatedAt = now
            }
        }
    }

    // MARK: - Fruit and timeline

    /// 补记记录在 M1 不补发浅果/实心果，避免回溯制造当日奖励。
    public static func setFruit(
        _ fruit: FruitState,
        entryID: UUID,
        now: Date = Date(),
        state: inout WishGroveState
    ) throws {
        guard let index = state.entries.firstIndex(where: { $0.id == entryID && $0.deletedAt == nil }) else {
            throw RecordError.entryNotFound
        }
        guard !state.entries[index].isBackfilled else {
            throw RecordError.backfilledEntriesDoNotGrantFruit
        }

        // R05 状态机：none→light、none/light→solid；solid 不可回退；同态重复设置幂等。
        let current = state.entries[index].fruitState
        let transitionAllowed: Bool
        switch (current, fruit) {
        case let (old, new) where old == new:
            transitionAllowed = true
        case (.none, .light), (.none, .solid), (.light, .solid):
            transitionAllowed = true
        default:
            transitionAllowed = false
        }
        guard transitionAllowed else {
            throw RecordError.fruitTransitionInvalid
        }

        state.entries[index].fruitState = fruit
        state.entries[index].fruitUpdatedAt = now
        state.entries[index].updatedAt = now
    }

    @discardableResult
    public static func addTimelineEvent(
        type: TimelineEventType,
        text: String? = nil,
        occurredAt: Date = Date(),
        entryID: UUID,
        now: Date = Date(),
        state: inout WishGroveState
    ) throws -> TimelineEvent {
        guard state.entries.contains(where: { $0.id == entryID && $0.deletedAt == nil }) else {
            throw RecordError.entryNotFound
        }

        let event = TimelineEvent(
            entryID: entryID,
            type: type,
            text: text,
            occurredAt: occurredAt,
            createdAt: now,
            updatedAt: now
        )
        state.events.append(event)
        return event
    }

    // MARK: - Species

    /// F02/R04：W1 首启一次性选树豁免。
    /// 仅在豁免未消耗时放行任意树种，保存 W1 选择并把该树种放入永久可用集合；
    /// 不改变 30/90/180 的后续解锁规则，也不豁免 W1 之后的树种切换。
    public static func selectInitialSpecies(
        _ species: Species,
        in state: inout WishGroveState
    ) throws {
        guard !state.speciesEntitlement.firstRunExemptionUsed else {
            throw RecordError.firstRunExemptionAlreadyUsed
        }

        state.speciesEntitlement.firstRunExemptionUsed = true
        state.speciesEntitlement.selectedSpeciesID = species.rawValue
        state.appSettings.onboardingSpeciesID = species.rawValue
        refreshEntitlementCaches(in: &state)
    }

    /// 换树种只改形态，不改阶段、叶片、果实与历史。
    /// 放行条件（F02）：达到终身门槛、已在永久解锁集合、或就是当前选中树种。
    /// 当前选中树种始终可选，避免删记录后把用户锁在自己选过的树外面。
    public static func selectSpecies(
        _ species: Species,
        in state: inout WishGroveState
    ) throws {
        guard isSpeciesUnlocked(species, in: state) else {
            throw RecordError.speciesLocked
        }

        state.selectedSpeciesID = species.rawValue
        refreshEntitlementCaches(in: &state)
    }

    /// 某树种当前是否可用：门槛、永久解锁集合、当前选中三者取并集。
    public static func isSpeciesUnlocked(_ species: Species, in state: WishGroveState) -> Bool {
        if species == state.species { return true }
        if state.speciesEntitlement.unlockedSpeciesIDs.contains(species.rawValue) { return true }
        return species.isUnlocked(lifetimeRecordedDays: lifetimeRecordedDayCount(in: state))
    }

    /// 当前可用树种，按解锁门槛从低到高排列。
    public static func unlockedSpecies(in state: WishGroveState) -> [Species] {
        Species.allCases.filter { isSpeciesUnlocked($0, in: state) }
    }

    /// 刷新 R10 权益缓存。
    /// 天数由有效记录实时计算；`unlockedSpeciesIDs` 是**只增不减**的永久集合：
    /// 已选中、曾达到门槛或 W1 豁免选中的树种，在删除记录后也不回收（F02）。
    public static func refreshEntitlementCaches(in state: inout WishGroveState) {
        let days = lifetimeRecordedDayCount(in: state)
        state.speciesEntitlement.lifetimeRecordedDayCountCache = days

        var permanent = Set(
            state.speciesEntitlement.unlockedSpeciesIDs
                .compactMap { Species(rawValue: $0) }
        )
        permanent.insert(.oak)
        permanent.formUnion(
            Species.allCases.filter { $0.isUnlocked(lifetimeRecordedDays: days) }
        )
        permanent.insert(state.species)

        state.speciesEntitlement.unlockedSpeciesIDs = Species.allCases
            .filter { permanent.contains($0) }
            .map(\.rawValue)
    }

    // MARK: - Year transition

    public static func markYearTransitionPresented(
        year: Int,
        state: inout WishGroveState
    ) {
        if !state.presentedTransitionYears.contains(year) {
            state.presentedTransitionYears.append(year)
        }
    }

    public static func hasPresentedYearTransition(_ year: Int, in state: WishGroveState) -> Bool {
        state.presentedTransitionYears.contains(year)
    }

    private static func year(fromDayKey key: String) -> Int {
        Int(key.prefix(4)) ?? Calendar.current.component(.year, from: Date())
    }
}
