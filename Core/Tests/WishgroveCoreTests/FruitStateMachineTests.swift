import XCTest
@testable import WishgroveCore

/// R05 果状态机：none→light、none/light→solid；solid 不可回退；同态幂等。
final class FruitStateMachineTests: XCTestCase {
    private var calendar: Calendar!
    private var now: Date!
    private var state: WishGroveState!

    override func setUp() {
        super.setUp()
        calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 30, hour: 10))!
        state = WishGroveState(createdAt: now)
    }

    @discardableResult
    private func writeToday() throws -> WishEntry {
        try RecordEngine.saveWish(text: "A wish", now: now, calendar: calendar, state: &state)
    }

    func testLightThenSolidIsAllowed() throws {
        let entry = try writeToday()
        try RecordEngine.setFruit(.light, entryID: entry.id, now: now, state: &state)
        try RecordEngine.setFruit(.solid, entryID: entry.id, now: now, state: &state)

        XCTAssertEqual(state.entries[0].fruitState, .solid)
    }

    func testNoneToSolidIsAllowed() throws {
        let entry = try writeToday()
        try RecordEngine.setFruit(.solid, entryID: entry.id, now: now, state: &state)
        XCTAssertEqual(state.entries[0].fruitState, .solid)
    }

    func testSameStateAssignmentIsIdempotent() throws {
        let entry = try writeToday()
        try RecordEngine.setFruit(.light, entryID: entry.id, now: now, state: &state)
        XCTAssertNoThrow(
            try RecordEngine.setFruit(.light, entryID: entry.id, now: now, state: &state)
        )
        try RecordEngine.setFruit(.solid, entryID: entry.id, now: now, state: &state)
        XCTAssertNoThrow(
            try RecordEngine.setFruit(.solid, entryID: entry.id, now: now, state: &state)
        )
    }

    func testSolidCannotRollBackToLightOrNone() throws {
        let entry = try writeToday()
        try RecordEngine.setFruit(.solid, entryID: entry.id, now: now, state: &state)

        XCTAssertThrowsError(
            try RecordEngine.setFruit(.light, entryID: entry.id, now: now, state: &state)
        ) { error in
            XCTAssertEqual(error as? RecordError, .fruitTransitionInvalid)
        }
        XCTAssertThrowsError(
            try RecordEngine.setFruit(.none, entryID: entry.id, now: now, state: &state)
        ) { error in
            XCTAssertEqual(error as? RecordError, .fruitTransitionInvalid)
        }

        // 拒绝回退后状态保持 solid。
        XCTAssertEqual(state.entries[0].fruitState, .solid)
    }

    func testLightCannotBeClearedToNone() throws {
        let entry = try writeToday()
        try RecordEngine.setFruit(.light, entryID: entry.id, now: now, state: &state)

        XCTAssertThrowsError(
            try RecordEngine.setFruit(.none, entryID: entry.id, now: now, state: &state)
        ) { error in
            XCTAssertEqual(error as? RecordError, .fruitTransitionInvalid)
        }
        XCTAssertEqual(state.entries[0].fruitState, .light)
    }
}
