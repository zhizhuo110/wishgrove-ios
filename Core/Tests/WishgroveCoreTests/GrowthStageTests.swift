import XCTest
@testable import WishgroveCore

/// R01：生长阶段唯一阈值（含闰年与 full），以及到四档美术资源的映射。
final class GrowthStageTests: XCTestCase {
    func testCommonYearBoundaries() {
        let days = 365
        XCTAssertEqual(GrowthStage.stage(recordedDays: 0, daysInYear: days), .seedling)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 5, daysInYear: days), .seedling)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 6, daysInYear: days), .bare2Small)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 12, daysInYear: days), .bare2Small)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 13, daysInYear: days), .bare2Grown)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 30, daysInYear: days), .bare2Grown)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 31, daysInYear: days), .bare3)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 90, daysInYear: days), .bare3)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 91, daysInYear: days), .bare4)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 364, daysInYear: days), .bare4)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 365, daysInYear: days), .full)
    }

    func testLeapYearNeeds366ForFull() {
        let days = 366
        XCTAssertEqual(GrowthStage.stage(recordedDays: 364, daysInYear: days), .bare4)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 365, daysInYear: days), .bare4)
        XCTAssertEqual(GrowthStage.stage(recordedDays: 366, daysInYear: days), .full)
    }

    func testNegativeCountClampsToSeedling() {
        XCTAssertEqual(GrowthStage.stage(recordedDays: -3, daysInYear: 365), .seedling)
    }

    func testArtMappingCollapsesToFourSkeletons() {
        XCTAssertEqual(GrowthStage.seedling.artStage, .t1)
        XCTAssertEqual(GrowthStage.bare2Small.artStage, .t1b)
        XCTAssertEqual(GrowthStage.bare2Grown.artStage, .t1b)
        XCTAssertEqual(GrowthStage.bare3.artStage, .t2)
        XCTAssertEqual(GrowthStage.bare4.artStage, .t4)
        XCTAssertEqual(GrowthStage.full.artStage, .t4)
    }

    func testDaysInRecordYearHandlesLeapYears() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        XCTAssertEqual(WishDayCalendar.daysInRecordYear(2026, calendar: calendar), 365)
        XCTAssertEqual(WishDayCalendar.daysInRecordYear(2024, calendar: calendar), 366)
    }
}
