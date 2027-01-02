import XCTest
@testable import WishgroveCore

/// R06/R10：设置默认值、AppSettings/SpeciesEntitlement 持久化与旧扁平 JSON 迁移。
final class SettingsAndEntitlementTests: XCTestCase {
    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }()

    func testDefaultValuesMatchR06() {
        let settings = AppSettings()
        XCTAssertEqual(settings.appearance, .system)
        XCTAssertFalse(settings.notificationEnabled)
        XCTAssertFalse(settings.appLockEnabled)
        XCTAssertTrue(settings.lastYearTodayEnabled)
        XCTAssertFalse(settings.iCloudSyncEnabled)
        XCTAssertFalse(settings.weatherEnabled)
        XCTAssertNil(settings.selectedPaperID)
        XCTAssertNil(settings.proEntitlementCache)
        XCTAssertFalse(settings.hasCompletedOnboarding)

        let entitlement = SpeciesEntitlement()
        XCTAssertEqual(entitlement.selectedSpeciesID, .some(Species.oak.rawValue))
        XCTAssertTrue(entitlement.unlockedSpeciesIDs.isEmpty)
        XCTAssertEqual(entitlement.lifetimeRecordedDayCountCache, 0)
        XCTAssertFalse(entitlement.firstRunExemptionUsed)
    }

    func testLegacyFlatJSONMigratesIntoNestedModels() throws {
        let json = """
        {
          "schemaVersion": 1,
          "createdAt": "2026-12-30T02:00:00Z",
          "hasCompletedOnboarding": true,
          "selectedSpeciesID": "pine",
          "paperThemeID": "warmLinen",
          "entries": [],
          "events": [],
          "presentedTransitionYears": []
        }
        """.data(using: .utf8)!

        let state = try decoder.decode(WishGroveState.self, from: json)

        XCTAssertTrue(state.appSettings.hasCompletedOnboarding)
        XCTAssertEqual(state.appSettings.selectedPaperID, "warmLinen")
        XCTAssertEqual(state.speciesEntitlement.selectedSpeciesID, "pine")
        // 兼容访问器与派生属性。
        XCTAssertTrue(state.hasCompletedOnboarding)
        XCTAssertEqual(state.paperThemeID, "warmLinen")
        XCTAssertEqual(state.selectedSpeciesID, "pine")
        XCTAssertEqual(state.species, .pine)
        // R06 例外默认值在迁移时仍然成立。
        XCTAssertTrue(state.appSettings.lastYearTodayEnabled)
        XCTAssertFalse(state.appSettings.iCloudSyncEnabled)
    }

    func testNestedSettingsRoundTrip() throws {
        var state = WishGroveState(createdAt: Date(timeIntervalSince1970: 1_800_000_000))
        state.appSettings.appearance = .dark
        state.appSettings.notificationEnabled = true
        state.appSettings.reminderTime = ReminderTime(hour: 21, minute: 30)
        state.appSettings.proEntitlementCache = ProEntitlementCache(
            isPro: true,
            activeProductID: "com.zhizhuo.wishgrove.pro.lifetime",
            lastValidatedAt: Date(timeIntervalSince1970: 1_800_000_000)
        )
        state.speciesEntitlement.firstRunExemptionUsed = true
        state.speciesEntitlement.lifetimeRecordedDayCountCache = 42

        let data = try encoder.encode(state)
        let decoded = try decoder.decode(WishGroveState.self, from: data)

        XCTAssertEqual(decoded.appSettings.appearance, .dark)
        XCTAssertTrue(decoded.appSettings.notificationEnabled)
        XCTAssertEqual(decoded.appSettings.reminderTime, ReminderTime(hour: 21, minute: 30))
        XCTAssertEqual(decoded.appSettings.proEntitlementCache?.isPro, true)
        XCTAssertEqual(decoded.appSettings.proEntitlementCache?.activeProductID,
                       "com.zhizhuo.wishgrove.pro.lifetime")
        XCTAssertTrue(decoded.speciesEntitlement.firstRunExemptionUsed)
        XCTAssertEqual(decoded.speciesEntitlement.lifetimeRecordedDayCountCache, 42)
    }

    func testEntitlementCachesRefreshAfterSpeciesChange() throws {
        var state = WishGroveState(createdAt: Date(timeIntervalSince1970: 1_800_000_000))
        let calendar = Calendar(identifier: .gregorian)
        var day = calendar.date(from: DateComponents(year: 2026, month: 1, day: 1, hour: 10))!
        for index in 0..<90 {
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

        try RecordEngine.selectSpecies(.pine, in: &state)

        XCTAssertEqual(state.speciesEntitlement.lifetimeRecordedDayCountCache, 90)
        XCTAssertEqual(Set(state.speciesEntitlement.unlockedSpeciesIDs), ["oak", "cherry", "pine"])
    }
}
