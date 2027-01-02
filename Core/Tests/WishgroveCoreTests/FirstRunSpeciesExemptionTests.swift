import XCTest
@testable import WishgroveCore

/// F02/R04：W1 首启一次性选树豁免，以及解锁集合永久不回收。
final class FirstRunSpeciesExemptionTests: XCTestCase {
    private let calendar = Calendar(identifier: .gregorian)

    private func makeState(days: Int, start: DateComponents = DateComponents(year: 2026, month: 1, day: 1)) -> WishGroveState {
        var state = WishGroveState(createdAt: Date(timeIntervalSince1970: 1_800_000_000))
        var day = calendar.date(from: start)!
        for index in 0..<days {
            let key = WishDayCalendar.dayKey(for: day, calendar: calendar)
            state.entries.append(
                WishEntry(
                    logicalDate: key,
                    recordYear: 2026,
                    createdAt: day,
                    updatedAt: day,
                    wishText: "Day \(index)",
                    fruitState: .none
                )
            )
            day = calendar.date(byAdding: .day, value: 1, to: day)!
        }
        return state
    }

    func testW1CanPickLockedSpeciesOnceAndPersistsChoice() throws {
        var state = makeState(days: 0)

        try RecordEngine.selectInitialSpecies(.olive, in: &state)

        XCTAssertTrue(state.speciesEntitlement.firstRunExemptionUsed)
        XCTAssertEqual(state.selectedSpeciesID, Species.olive.rawValue)
        XCTAssertEqual(state.appSettings.onboardingSpeciesID, Species.olive.rawValue)
        XCTAssertTrue(state.speciesEntitlement.unlockedSpeciesIDs.contains(Species.olive.rawValue))
    }

    func testW1ExemptionDoesNotChangeLaterThresholds() throws {
        var state = makeState(days: 0)
        try RecordEngine.selectInitialSpecies(.olive, in: &state)

        // W1 之后，未达门槛且不在永久集合的树种仍然锁定。
        XCTAssertThrowsError(try RecordEngine.selectSpecies(.pine, in: &state)) { error in
            XCTAssertEqual(error as? RecordError, .speciesLocked)
        }

        // 豁免本身不能再用第二次。
        XCTAssertThrowsError(try RecordEngine.selectInitialSpecies(.cherry, in: &state)) { error in
            XCTAssertEqual(error as? RecordError, .firstRunExemptionAlreadyUsed)
        }
    }

    func testW1ChoiceStaysUnlockedAfterSwitchingToFreeOak() throws {
        var state = makeState(days: 0)
        try RecordEngine.selectInitialSpecies(.olive, in: &state)

        // 切回免费 Oak 后，Olive 已在永久集合中，不能因为「不再是当前树种」被收回。
        try RecordEngine.selectSpecies(.oak, in: &state)
        XCTAssertEqual(state.species, .oak)
        XCTAssertTrue(RecordEngine.isSpeciesUnlocked(.olive, in: state))
        XCTAssertNoThrow(try RecordEngine.selectSpecies(.olive, in: &state))
    }

    func testThresholdUnlockIsPermanentAfterDeletingRecords() throws {
        var state = makeState(days: 30)
        RecordEngine.refreshEntitlementCaches(in: &state)
        XCTAssertTrue(state.speciesEntitlement.unlockedSpeciesIDs.contains(Species.cherry.rawValue))

        // 删除全部记录（软删除），终身天数跌回 0。
        let ids = state.entries.map(\.id)
        for id in ids {
            try RecordEngine.deleteEntry(id: id, state: &state)
        }
        RecordEngine.refreshEntitlementCaches(in: &state)

        XCTAssertEqual(RecordEngine.lifetimeRecordedDayCount(in: state), 0)
        XCTAssertTrue(state.speciesEntitlement.unlockedSpeciesIDs.contains(Species.cherry.rawValue))
        XCTAssertTrue(RecordEngine.isSpeciesUnlocked(.cherry, in: state))
        XCTAssertNoThrow(try RecordEngine.selectSpecies(.cherry, in: &state))
        // 未达到过的 Pine 仍锁定。
        XCTAssertFalse(RecordEngine.isSpeciesUnlocked(.pine, in: state))
    }

    func testCurrentSpeciesRemainsSelectableEvenIfMissingFromPermanentSet() throws {
        // 模拟旧版本存档：选中 Pine 但解锁缓存为空、记录已被删光。
        var state = makeState(days: 0)
        state.selectedSpeciesID = Species.pine.rawValue
        state.speciesEntitlement.unlockedSpeciesIDs = []

        XCTAssertTrue(RecordEngine.isSpeciesUnlocked(.pine, in: state))
        XCTAssertNoThrow(try RecordEngine.selectSpecies(.pine, in: &state))
        // 选择后补进永久集合。
        XCTAssertTrue(state.speciesEntitlement.unlockedSpeciesIDs.contains(Species.pine.rawValue))
    }
}
