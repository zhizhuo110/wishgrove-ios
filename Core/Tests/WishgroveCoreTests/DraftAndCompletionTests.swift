import XCTest
@testable import WishgroveCore

/// R11：草稿按 logicalDate 独立保存；completionMode 默认值与旧档解码。
final class DraftAndCompletionTests: XCTestCase {
    private var calendar: Calendar!
    private var now: Date!

    override func setUp() {
        super.setUp()
        calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 30, hour: 10))!
    }

    func testDraftsForDifferentDatesCoexistAndOverwrite() {
        var state = WishGroveState(createdAt: now)

        RecordEngine.saveDraft(logicalDate: "2026-12-30", text: "Today half", now: now, state: &state)
        RecordEngine.saveDraft(logicalDate: "2026-12-29", text: "Backfill half", now: now, state: &state)

        XCTAssertEqual(RecordEngine.draft(for: "2026-12-30", in: state)?.text, "Today half")
        XCTAssertEqual(RecordEngine.draft(for: "2026-12-29", in: state)?.text, "Backfill half")

        RecordEngine.saveDraft(logicalDate: "2026-12-30", text: "Edited half", now: now, state: &state)
        XCTAssertEqual(state.drafts.count, 2)
        XCTAssertEqual(RecordEngine.draft(for: "2026-12-30", in: state)?.text, "Edited half")

        RecordEngine.clearDraft(logicalDate: "2026-12-29", state: &state)
        XCTAssertNil(RecordEngine.draft(for: "2026-12-29", in: state))
        XCTAssertNotNil(RecordEngine.draft(for: "2026-12-30", in: state))
    }

    func testEmptyDraftIsRemoved() {
        var state = WishGroveState(createdAt: now)
        RecordEngine.saveDraft(logicalDate: "2026-12-30", text: "temp", now: now, state: &state)
        RecordEngine.saveDraft(logicalDate: "2026-12-30", text: "   ", now: now, state: &state)
        XCTAssertNil(RecordEngine.draft(for: "2026-12-30", in: state))
    }

    func testSuccessfulSaveClearsThatDatesDraft() throws {
        var state = WishGroveState(createdAt: now)
        RecordEngine.saveDraft(logicalDate: "2026-12-30", text: "half", now: now, state: &state)
        RecordEngine.saveDraft(logicalDate: "2026-12-29", text: "other", now: now, state: &state)

        _ = try RecordEngine.saveWish(text: "Done", now: now, calendar: calendar, state: &state)

        XCTAssertNil(RecordEngine.draft(for: "2026-12-30", in: state))
        XCTAssertNotNil(RecordEngine.draft(for: "2026-12-29", in: state))
    }

    func testCompletionModeDefaultsAndPersists() throws {
        var state = WishGroveState(createdAt: now)

        let normal = try RecordEngine.saveWish(text: "Now", now: now, calendar: calendar, state: &state)
        XCTAssertEqual(normal.completionMode, .doneAvailable)

        let later = try RecordEngine.saveWish(
            text: "Later",
            logicalDate: "2026-12-29",
            completionMode: .waitForLater,
            now: now,
            calendar: calendar,
            state: &state
        )
        XCTAssertEqual(later.completionMode, .waitForLater)

        // 同日编辑且不传 completionMode 时保持原值。
        let edited = try RecordEngine.saveWish(text: "Later edited", logicalDate: "2026-12-29", now: now, calendar: calendar, state: &state)
        XCTAssertEqual(edited.completionMode, .waitForLater)
    }

    func testLegacyEntryJSONWithoutCompletionModeDecodesDefault() throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let entry = WishEntry(
            logicalDate: "2026-12-30",
            recordYear: 2026,
            createdAt: now,
            updatedAt: now,
            wishText: "old",
            fruitState: .none
        )
        var json = try JSONSerialization.jsonObject(with: encoder.encode(entry)) as! [String: Any]
        json.removeValue(forKey: "completionMode")
        let data = try JSONSerialization.data(withJSONObject: json)

        let decoded = try decoder.decode(WishEntry.self, from: data)
        XCTAssertEqual(decoded.completionMode, .doneAvailable)
    }

    func testLegacyStateJSONWithoutDraftsDecodesEmpty() throws {
        let json = """
        {
          "schemaVersion": 1,
          "createdAt": "2026-12-30T02:00:00Z",
          "hasCompletedOnboarding": false,
          "selectedSpeciesID": "oak",
          "entries": [],
          "events": [],
          "presentedTransitionYears": []
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let state = try decoder.decode(WishGroveState.self, from: json)
        XCTAssertTrue(state.drafts.isEmpty)
        XCTAssertEqual(state.species, .oak)
    }
}
