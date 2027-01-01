import XCTest
@testable import WishgroveCore

final class RecordEngineTests: XCTestCase {
    private var calendar: Calendar!
    private var now: Date!
    private var state: WishGroveState!

    override func setUp() {
        super.setUp()
        calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        now = makeDate(2026, 12, 30, 10, 0)
        state = WishGroveState(createdAt: now)
    }

    func testSameDayEditDoesNotIncreaseCountAndKeepsFruit() throws {
        let first = try write(text: "First wish")
        try RecordEngine.setFruit(.light, entryID: first.id, now: now, state: &state)
        let edited = try write(text: "Edited wish")

        XCTAssertEqual(first.id, edited.id)
        XCTAssertEqual(edited.wishText, "Edited wish")
        XCTAssertEqual(edited.fruitState, .light)
        XCTAssertEqual(RecordEngine.recordedDayCount(year: 2026, in: state), 1)
    }

    func testEmptyWishIsRejected() {
        XCTAssertThrowsError(try write(text: "   ")) { error in
            XCTAssertEqual(error as? RecordError, .emptyWishText)
        }
    }

    func testBackfillCountsDayButDoesNotGrantFruit() throws {
        let backfilled = try write(day: "2026-12-23", text: "Late wish")

        XCTAssertTrue(backfilled.isBackfilled)
        XCTAssertEqual(backfilled.source, .backfill)
        XCTAssertEqual(RecordEngine.recordedDayCount(year: 2026, in: state), 1)
        XCTAssertThrowsError(
            try RecordEngine.setFruit(.solid, entryID: backfilled.id, now: now, state: &state)
        ) { error in
            XCTAssertEqual(error as? RecordError, .backfilledEntriesDoNotGrantFruit)
        }
    }

    func testEighthDayOutsideBackfillWindowIsRejected() {
        XCTAssertThrowsError(try write(day: "2026-12-22", text: "Too late")) { error in
            XCTAssertEqual(error as? RecordError, .backfillWindowExpired)
        }
    }

    func testFutureDateIsRejected() {
        XCTAssertThrowsError(try write(day: "2026-12-31", text: "Tomorrow")) { error in
            XCTAssertEqual(error as? RecordError, .futureDateNotWritable)
        }
    }

    func testCrossYearBackfillBelongsToPreviousRecordYear() throws {
        let januaryThird = makeDate(2027, 1, 3, 10, 0)
        let old = try RecordEngine.saveWish(
            text: "Old year wish",
            logicalDate: "2026-12-30",
            now: januaryThird,
            calendar: calendar,
            state: &state
        )

        XCTAssertEqual(old.recordYear, 2026)
        XCTAssertEqual(RecordEngine.recordedDayCount(year: 2026, in: state), 1)
        XCTAssertEqual(RecordEngine.recordedDayCount(year: 2027, in: state), 0)
    }

    func testDeleteRecomputesCountAndSoftDeletesEvents() throws {
        let today = try write(text: "Today")
        let yesterday = try write(day: "2026-12-29", text: "Yesterday")
        try RecordEngine.addTimelineEvent(
            type: .done,
            entryID: today.id,
            now: now,
            state: &state
        )

        XCTAssertEqual(RecordEngine.recordedDayCount(year: 2026, in: state), 2)

        try RecordEngine.deleteEntry(id: today.id, now: now, state: &state)

        XCTAssertEqual(RecordEngine.recordedDayCount(year: 2026, in: state), 1)
        XCTAssertNil(RecordEngine.activeEntry(on: "2026-12-30", in: state))
        XCTAssertEqual(RecordEngine.activeEvents(for: today.id, in: state).count, 0)
        XCTAssertNotNil(RecordEngine.activeEntry(on: yesterday.logicalDate, in: state))
    }

    func testAnnualStageResetsButSpeciesUnlockIsLifetime() {
        // R01 新阈值（平年 365）。
        XCTAssertEqual(GrowthStage.stage(recordedDays: 0, daysInYear: 365), .seedling)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 5, daysInYear: 365), .seedling)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 6, daysInYear: 365), .bare2Small)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 12, daysInYear: 365), .bare2Small)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 13, daysInYear: 365), .bare2Grown)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 30, daysInYear: 365), .bare2Grown)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 31, daysInYear: 365), .bare3)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 90, daysInYear: 365), .bare3)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 91, daysInYear: 365), .bare4)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 364, daysInYear: 365), .bare4)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 365, daysInYear: 365), .full)

        // 美术适配档：6–30 共用 bare2，91 起共用满枝骨架。
        XCTAssertEqual(GrowthStage.stage(recordedDays: 8, daysInYear: 365).artStage, .t1b)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 31, daysInYear: 365).artStage, .t2)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 91, daysInYear: 365).artStage, .t4)

        XCTAssertTrue(Species.pine.isUnlocked(lifetimeRecordedDays: 90))
        XCTAssertFalse(Species.olive.isUnlocked(lifetimeRecordedDays: 179))

        // 新记录年只有 0 天，阶段回到 seedling；终身解锁的 Pine 不应被重新锁定。
        let newYearStage = GrowthStage.stage(recordedDays: 0, daysInYear: 365)
        XCTAssertEqual(newYearStage, .seedling)
        XCTAssertTrue(Species.pine.isUnlocked(lifetimeRecordedDays: 100))
    }

    func testTimelineEventDoesNotCreateAnotherRecordDay() throws {
        let entry = try write(text: "With events")
        try RecordEngine.addTimelineEvent(type: .wake, entryID: entry.id, now: now, state: &state)
        try RecordEngine.addTimelineEvent(type: .sleep, entryID: entry.id, now: now, state: &state)

        XCTAssertEqual(RecordEngine.recordedDayCount(year: 2026, in: state), 1)
        XCTAssertEqual(RecordEngine.activeEvents(for: entry.id, in: state).count, 2)
    }

    @discardableResult
    private func write(day: String? = nil, text: String = "Wish") throws -> WishEntry {
        try RecordEngine.saveWish(
            text: text,
            logicalDate: day,
            now: now,
            calendar: calendar,
            state: &state
        )
    }

    private func makeDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }
}
