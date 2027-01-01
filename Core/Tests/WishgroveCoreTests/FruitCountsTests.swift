import XCTest
@testable import WishgroveCore

/// R05：doneCount = light + solid，comeTrueCount = solid，done 包含已成真。
final class FruitCountsTests: XCTestCase {
    private func makeEntry(year: Int, fruit: FruitState, deleted: Bool = false) -> WishEntry {
        let date = Calendar(identifier: .gregorian)
            .date(from: DateComponents(year: year, month: 6, day: 1, hour: 10))!
        return WishEntry(
            logicalDate: "\(year)-06-01",
            recordYear: year,
            createdAt: date,
            updatedAt: date,
            wishText: "wish",
            fruitState: fruit,
            deletedAt: deleted ? date : nil
        )
    }

    func testDoneIncludesComeTrue() {
        var state = WishGroveState(createdAt: Date())
        state.entries = [
            makeEntry(year: 2026, fruit: .none),
            makeEntry(year: 2026, fruit: .light),
            makeEntry(year: 2026, fruit: .light),
            makeEntry(year: 2026, fruit: .solid)
        ]

        let counts = RecordEngine.fruitCounts(year: 2026, in: state)

        XCTAssertEqual(counts.lightFruitCount, 2)
        XCTAssertEqual(counts.solidFruitCount, 1)
        XCTAssertEqual(counts.doneCount, 3)
        XCTAssertEqual(counts.comeTrueCount, 1)
        XCTAssertGreaterThanOrEqual(counts.doneCount, counts.comeTrueCount)
    }

    func testDeletedAndOtherYearsExcluded() {
        var state = WishGroveState(createdAt: Date())
        state.entries = [
            makeEntry(year: 2026, fruit: .solid),
            makeEntry(year: 2026, fruit: .light, deleted: true),
            makeEntry(year: 2025, fruit: .solid)
        ]

        let yearCounts = RecordEngine.fruitCounts(year: 2026, in: state)
        XCTAssertEqual(yearCounts.solidFruitCount, 1)
        XCTAssertEqual(yearCounts.lightFruitCount, 0)
        XCTAssertEqual(yearCounts.doneCount, 1)

        let allCounts = RecordEngine.fruitCounts(in: state)
        XCTAssertEqual(allCounts.solidFruitCount, 2)
        XCTAssertEqual(allCounts.doneCount, 2)
    }

    func testEmptyYearIsZero() {
        let state = WishGroveState(createdAt: Date())
        let counts = RecordEngine.fruitCounts(year: 2026, in: state)
        XCTAssertEqual(counts.doneCount, 0)
        XCTAssertEqual(counts.comeTrueCount, 0)
    }
}
