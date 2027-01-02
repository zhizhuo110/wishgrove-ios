import XCTest
@testable import WishgroveCore

final class WishDayCalendarTests: XCTestCase {
    private var calendar: Calendar!

    override func setUp() {
        super.setUp()
        calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
    }

    func testBoundaryAt4AM() {
        let lateNight = makeDate(2026, 12, 30, 23, 59)
        let afterMidnightBeforeBoundary = makeDate(2026, 12, 31, 0, 30)
        let afterBoundary = makeDate(2026, 12, 31, 4, 0)

        XCTAssertEqual(WishDayCalendar.dayKey(for: lateNight, calendar: calendar), "2026-12-30")
        XCTAssertEqual(WishDayCalendar.dayKey(for: afterMidnightBeforeBoundary, calendar: calendar), "2026-12-30")
        XCTAssertEqual(WishDayCalendar.dayKey(for: afterBoundary, calendar: calendar), "2026-12-31")
    }

    func testYearSwitchesAtJan1FourAM() {
        let beforeYearBoundary = makeDate(2027, 1, 1, 2, 0)
        let afterYearBoundary = makeDate(2027, 1, 1, 4, 0)

        XCTAssertEqual(WishDayCalendar.recordYear(for: beforeYearBoundary, calendar: calendar), 2026)
        XCTAssertEqual(WishDayCalendar.dayKey(for: beforeYearBoundary, calendar: calendar), "2026-12-31")
        XCTAssertEqual(WishDayCalendar.recordYear(for: afterYearBoundary, calendar: calendar), 2027)
    }

    func testBackfillWindowIncludesSeventhLogicalDayOnly() {
        let now = makeDate(2026, 12, 30, 10, 0)

        XCTAssertTrue(WishDayCalendar.canBackfill(dayKey: "2026-12-23", now: now, calendar: calendar))
        XCTAssertFalse(WishDayCalendar.canBackfill(dayKey: "2026-12-22", now: now, calendar: calendar))
        XCTAssertFalse(WishDayCalendar.canBackfill(dayKey: "2026-12-30", now: now, calendar: calendar))
        XCTAssertTrue(WishDayCalendar.isFutureLogicalDay("2026-12-31", now: now, calendar: calendar))
    }

    func testBackfillRangeCrossesRecordYear() {
        // 2027-01-02 10:00 已过 04:00 日界；D−7 落在上一记录年。
        let now = makeDate(2027, 1, 2, 10, 0)
        let range = WishDayCalendar.backfillRange(now: now, calendar: calendar)

        XCTAssertEqual(range, [
            "2026-12-26",
            "2026-12-27",
            "2026-12-28",
            "2026-12-29",
            "2026-12-30",
            "2026-12-31",
            "2027-01-01"
        ])
        XCTAssertTrue(WishDayCalendar.canBackfill(dayKey: "2026-12-26", now: now, calendar: calendar))
        XCTAssertFalse(WishDayCalendar.canBackfill(dayKey: "2026-12-25", now: now, calendar: calendar))
    }

    func testBeforeFourAMStillUsesPreviousLogicalDayRange() {
        // 2027-01-01 02:00 仍属于 2026-12-31，窗口不应出现 2027 日期。
        let now = makeDate(2027, 1, 1, 2, 0)
        let range = WishDayCalendar.backfillRange(now: now, calendar: calendar)

        XCTAssertEqual(range.first, "2026-12-24")
        XCTAssertEqual(range.last, "2026-12-30")
        XCTAssertFalse(range.contains("2026-12-31"))
    }

    func testLeapDayIsValidLogicalDate() {
        let leapDay = "2028-02-29"
        XCTAssertNotNil(WishDayCalendar.noonDate(from: leapDay, calendar: calendar))
        XCTAssertEqual(WishDayCalendar.recordYear(for: WishDayCalendar.noonDate(from: leapDay, calendar: calendar)!, calendar: calendar), 2028)
    }

    private func makeDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }
}
