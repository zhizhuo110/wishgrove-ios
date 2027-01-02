import XCTest
@testable import WishgroveCore

/// 模拟「杀进程后重新打开」：落盘后换一个全新的 Store 实例读盘，
/// 用它验证重启不会丢当天叶子、也不会丢纸色选择。
final class PersistenceTests: XCTestCase {
    private var directory: URL!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("wishgrove-tests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: directory)
    }

    private func store() -> JSONWishStore {
        JSONWishStore(fileURL: directory.appendingPathComponent("state.json"))
    }

    func testRelaunchKeepsTodayLeafAndPaper() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 30, hour: 10))!

        var state = WishGroveState(createdAt: now)
        _ = try RecordEngine.saveWish(text: "First snow on the roof.", now: now, calendar: calendar, state: &state)
        state.paperThemeID = PaperTheme.morningAir.rawValue
        try store().save(state)

        // 新实例 = 下一次启动
        let relaunched = store().load(createdAt: now)

        XCTAssertEqual(relaunched.entries.count, 1)
        XCTAssertEqual(relaunched.entries.first?.wishText, "First snow on the roof.")
        XCTAssertEqual(relaunched.paperTheme, .morningAir)
        XCTAssertEqual(
            RecordEngine.recordedDayCount(year: 2026, in: relaunched),
            1
        )
        XCTAssertNotNil(RecordEngine.activeEntry(on: WishDayCalendar.dayKey(for: now, calendar: calendar), in: relaunched))
    }

    func testDeletingALeafSurvivesRelaunch() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 30, hour: 10))!

        var state = WishGroveState(createdAt: now)
        let entry = try RecordEngine.saveWish(text: "Delete me", now: now, calendar: calendar, state: &state)
        try RecordEngine.deleteEntry(id: entry.id, now: now, state: &state)
        try store().save(state)

        let relaunched = store().load(createdAt: now)

        XCTAssertEqual(RecordEngine.recordedDayCount(year: 2026, in: relaunched), 0)
        XCTAssertNil(RecordEngine.activeEntry(on: WishDayCalendar.dayKey(for: now, calendar: calendar), in: relaunched))
    }

    func testDeleteAllDataRemovesPersistedState() throws {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        var state = WishGroveState(createdAt: now)
        _ = try RecordEngine.saveWish(text: "Will be erased", now: now, state: &state)
        let dataStore = store()
        try dataStore.save(state)
        XCTAssertTrue(FileManager.default.fileExists(atPath: dataStore.fileURL.path))

        try dataStore.deleteAllData()
        XCTAssertFalse(FileManager.default.fileExists(atPath: dataStore.fileURL.path))

        let relaunched = dataStore.load(createdAt: now)
        XCTAssertTrue(relaunched.entries.isEmpty)
        XCTAssertFalse(relaunched.hasCompletedOnboarding)
    }

    func testDeleteAllDataWhenFileMissingDoesNotThrow() throws {
        XCTAssertNoThrow(try store().deleteAllData())
    }

    func testMissingFileStartsFreshOnSage() {
        let fresh = store().load(createdAt: Date(timeIntervalSince1970: 1_800_000_000))

        XCTAssertTrue(fresh.entries.isEmpty)
        XCTAssertNil(fresh.paperThemeID)
        XCTAssertEqual(fresh.paperTheme, .sage)
    }
}
