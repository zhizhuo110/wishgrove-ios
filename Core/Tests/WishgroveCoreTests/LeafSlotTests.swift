import XCTest
@testable import WishgroveCore

final class LeafSlotTests: XCTestCase {
    private var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        cal.firstWeekday = 2
        return cal
    }

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12) -> Date {
        var comps = DateComponents()
        comps.year = y
        comps.month = m
        comps.day = d
        comps.hour = h
        return calendar.date(from: comps)!
    }

    private func emptyState() -> WishGroveState {
        WishGroveState(createdAt: date(2026, 3, 1))
    }

    func testDayCountHandlesLeapYear() {
        XCTAssertEqual(LeafSlotRules.dayCount(forRecordYear: 2026, calendar: calendar), 365)
        XCTAssertEqual(LeafSlotRules.dayCount(forRecordYear: 2028, calendar: calendar), 366)
        XCTAssertEqual(LeafSlotRules.dayCount(forRecordYear: 2027, calendar: calendar), 365)
    }

    func testSaveWishAssignsFirstFreeSlot() throws {
        var state = emptyState()
        let first = try RecordEngine.saveWish(text: "写第一句", now: date(2026, 3, 2), calendar: calendar, state: &state)
        XCTAssertEqual(first.slotIndex, 1)

        let second = try RecordEngine.saveWish(text: "写第二句", now: date(2026, 3, 3), calendar: calendar, state: &state)
        XCTAssertEqual(second.slotIndex, 2)

        var third = try RecordEngine.saveWish(text: "写第三句", now: date(2026, 3, 4), calendar: calendar, state: &state)
        XCTAssertEqual(third.slotIndex, 3)

        // 改同一天的文字不换位、不新增
        third = try RecordEngine.saveWish(text: "改过的第三句", now: date(2026, 3, 4, 18), calendar: calendar, state: &state)
        XCTAssertEqual(third.slotIndex, 3)
        XCTAssertEqual(state.entries.count, 3)
    }

    func testAssignSpecificSlotAndOccupiedRejected() throws {
        var state = emptyState()
        let a = try RecordEngine.saveWish(text: "甲", now: date(2026, 3, 2), calendar: calendar, state: &state)
        let b = try RecordEngine.saveWish(text: "乙", now: date(2026, 3, 3), calendar: calendar, state: &state)

        let moved = try RecordEngine.assignSlot(88, to: a.id, state: &state)
        XCTAssertEqual(moved.slotIndex, 88)

        XCTAssertThrowsError(try RecordEngine.assignSlot(88, to: b.id, state: &state)) { error in
            XCTAssertEqual(error as? RecordError, .slotOccupied)
        }
        XCTAssertEqual(RecordEngine.occupiedSlots(recordYear: 2026, in: state), [88, 2])
    }

    func testSlotOutOfRangeForYear() throws {
        var state = emptyState()
        let a = try RecordEngine.saveWish(text: "甲", now: date(2026, 3, 2), calendar: calendar, state: &state)

        XCTAssertThrowsError(try RecordEngine.assignSlot(0, to: a.id, state: &state)) { error in
            XCTAssertEqual(error as? RecordError, .slotOutOfRange)
        }
        XCTAssertThrowsError(try RecordEngine.assignSlot(366, to: a.id, state: &state)) { error in
            XCTAssertEqual(error as? RecordError, .slotOutOfRange)
        }
        // 闰年 366 合法
        XCTAssertEqual(LeafSlotRules.slotRange(forRecordYear: 2028, calendar: calendar).upperBound, 366)
    }

    func testReassignOnlyOnce() throws {
        var state = emptyState()
        let a = try RecordEngine.saveWish(text: "甲", now: date(2026, 3, 2), calendar: calendar, state: &state)
        // 首次落位不算改位，之后只允许再挪一次
        try RecordEngine.assignSlot(10, to: a.id, state: &state)

        XCTAssertThrowsError(try RecordEngine.assignSlot(11, to: a.id, state: &state)) { error in
            XCTAssertEqual(error as? RecordError, .slotChangeLimitReached)
        }
        XCTAssertEqual(state.entries.first?.slotIndex, 10)
        XCTAssertEqual(state.entries.first?.slotChanges, 1)
    }

    func testSameSlotSetTwiceIsNoOp() throws {
        var state = emptyState()
        let a = try RecordEngine.saveWish(text: "甲", now: date(2026, 3, 2), calendar: calendar, state: &state)
        try RecordEngine.assignSlot(7, to: a.id, state: &state)
        let again = try RecordEngine.assignSlot(7, to: a.id, state: &state)
        XCTAssertEqual(again.slotChanges, 1)
        XCTAssertEqual(again.slotIndex, 7)
    }

    func testDeletedEntryFreesSlot() throws {
        var state = emptyState()
        let a = try RecordEngine.saveWish(text: "甲", now: date(2026, 3, 2), calendar: calendar, state: &state)
        try RecordEngine.deleteEntry(id: a.id, now: date(2026, 3, 5), state: &state)
        XCTAssertTrue(RecordEngine.occupiedSlots(recordYear: 2026, in: state).isEmpty)
        XCTAssertEqual(RecordEngine.freeSlotCount(recordYear: 2026, in: state), 365)

        let b = try RecordEngine.saveWish(text: "乙", now: date(2026, 3, 6), calendar: calendar, state: &state)
        XCTAssertEqual(b.slotIndex, 1)
    }

    func testUnknownSlotDecodesAsNilForLegacyDocs() throws {
        let json = """
        {"id":"11111111-1111-1111-1111-111111111111","logicalDate":"2026-03-02","recordYear":2026,
         "createdAt":0,"updatedAt":0,"wishText":"旧文档","source":"manual","isBackfilled":false,"fruitState":"none"}
        """
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .deferredToDate
        let entry = try decoder.decode(WishEntry.self, from: Data(json.utf8))
        XCTAssertNil(entry.slotIndex)
        XCTAssertEqual(entry.slotChanges, 0)
    }
}
