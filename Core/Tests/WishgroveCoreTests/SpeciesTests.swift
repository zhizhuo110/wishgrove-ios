import XCTest
@testable import WishgroveCore

/// 树种解锁读终身累计记录日（0/30/90/180），换树种只改形态。
final class SpeciesTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        return calendar
    }

    private func date(year: Int, month: Int, day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 10))!
    }

    /// 直接写入 N 条不同日期的愿望，制造终身累计天数。
    private func state(withLifetimeDays days: Int) -> WishGroveState {
        var state = WishGroveState(createdAt: date(year: 2026, month: 1, day: 1))
        var cursor = date(year: 2026, month: 1, day: 1)
        for index in 0..<days {
            let key = WishDayCalendar.dayKey(for: cursor, calendar: calendar)
            state.entries.append(
                WishEntry(
                    logicalDate: key,
                    recordYear: Int(key.prefix(4)) ?? 2026,
                    createdAt: cursor,
                    updatedAt: cursor,
                    wishText: "Day \(index + 1)",
                    fruitState: .none
                )
            )
            cursor = calendar.date(byAdding: .day, value: 1, to: cursor)!
        }
        return state
    }

    func testUnlockThresholds() {
        XCTAssertEqual(Species.oak.requiredLifetimeDays, 0)
        XCTAssertEqual(Species.cherry.requiredLifetimeDays, 30)
        XCTAssertEqual(Species.pine.requiredLifetimeDays, 90)
        XCTAssertEqual(Species.olive.requiredLifetimeDays, 180)

        XCTAssertTrue(Species.cherry.isUnlocked(lifetimeRecordedDays: 30))
        XCTAssertFalse(Species.cherry.isUnlocked(lifetimeRecordedDays: 29))
        XCTAssertTrue(Species.pine.isUnlocked(lifetimeRecordedDays: 90))
        XCTAssertFalse(Species.pine.isUnlocked(lifetimeRecordedDays: 89))
        XCTAssertTrue(Species.olive.isUnlocked(lifetimeRecordedDays: 180))
        XCTAssertFalse(Species.olive.isUnlocked(lifetimeRecordedDays: 179))
    }

    func testDefaultSpeciesIsOakAndUnknownIDFallsBackToOak() {
        XCTAssertEqual(WishGroveState(createdAt: Date()).species, .oak)

        var state = WishGroveState(createdAt: Date())
        state.selectedSpeciesID = "baobab"
        XCTAssertEqual(state.species, .oak)

        state.selectedSpeciesID = nil
        XCTAssertEqual(state.species, .oak)
    }

    func testSelectLockedSpeciesThrows() {
        var state = state(withLifetimeDays: 29)
        XCTAssertThrowsError(try RecordEngine.selectSpecies(.cherry, in: &state)) { error in
            XCTAssertEqual(error as? RecordError, .speciesLocked)
        }
        XCTAssertEqual(state.species, .oak)
    }

    func testSelectUnlockedSpeciesPersistsInDocument() throws {
        var state = state(withLifetimeDays: 90)
        XCTAssertEqual(RecordEngine.unlockedSpecies(in: state), [.oak, .cherry, .pine])

        try RecordEngine.selectSpecies(.pine, in: &state)

        XCTAssertEqual(state.selectedSpeciesID, "pine")
        XCTAssertEqual(state.species, .pine)
    }

    func testChangingSpeciesKeepsStageLeavesAndHistory() throws {
        var state = state(withLifetimeDays: 95)
        let daysBefore = RecordEngine.lifetimeRecordedDayCount(in: state)
        let year = 2026
        let recordedBefore = RecordEngine.recordedDayCount(year: year, in: state)
        let entriesBefore = state.entries.count

        try RecordEngine.selectSpecies(.pine, in: &state)

        XCTAssertEqual(RecordEngine.lifetimeRecordedDayCount(in: state), daysBefore)
        XCTAssertEqual(RecordEngine.recordedDayCount(year: year, in: state), recordedBefore)
        XCTAssertEqual(state.entries.count, entriesBefore)
        // 95 个记录日落在 R01 的 91...(年末-1) = bare4，美术档为 t4。
        let stageNow = date(year: 2026, month: 4, day: 6)
        XCTAssertEqual(RecordEngine.growthStage(in: state, now: stageNow, calendar: calendar), .bare4)
        XCTAssertEqual(RecordEngine.currentStage(in: state, now: stageNow, calendar: calendar), .t4)
    }

    /// 删掉记录导致累计天数掉回门槛以下时，不能把用户锁在自己已经选中的树种外面。
    func testAlreadySelectedSpeciesStaysSelectableAfterDeletion() throws {
        var state = state(withLifetimeDays: 30)
        try RecordEngine.selectSpecies(.cherry, in: &state)

        state.entries.removeLast(5)
        XCTAssertEqual(RecordEngine.lifetimeRecordedDayCount(in: state), 25)
        XCTAssertFalse(Species.cherry.isUnlocked(lifetimeRecordedDays: 25))

        XCTAssertNoThrow(try RecordEngine.selectSpecies(.cherry, in: &state))
        XCTAssertThrowsError(try RecordEngine.selectSpecies(.olive, in: &state))
    }
}
