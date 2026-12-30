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

    func testLeapDayIsValidLogicalDate() {
        let leapDay = "2028-02-29"
        XCTAssertNotNil(WishDayCalendar.noonDate(from: leapDay, calendar: calendar))
        XCTAssertEqual(WishDayCalendar.recordYear(for: WishDayCalendar.noonDate(from: leapDay, calendar: calendar)!, calendar: calendar), 2028)
    }

    private func makeDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }
}
