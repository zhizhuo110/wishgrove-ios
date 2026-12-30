import XCTest
@testable import WishgroveCore

final class PaperThemeTests: XCTestCase {
    private func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    private func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    func testLegacyDocumentWithoutPaperKeyFallsBackToSage() throws {
        let legacy = """
        {
          "schemaVersion": 1,
          "createdAt": "2026-12-01T04:00:00Z",
          "hasCompletedOnboarding": true,
          "selectedSpeciesID": "oak",
          "entries": [],
          "events": [],
          "presentedTransitionYears": []
        }
        """

        let state = try decoder().decode(WishGroveState.self, from: Data(legacy.utf8))

        XCTAssertNil(state.paperThemeID)
        XCTAssertEqual(state.paperTheme, .sage)
    }

    func testPaperThemeRoundTripsThroughJSON() throws {
        var state = WishGroveState(createdAt: Date(timeIntervalSince1970: 1_800_000_000))
        state.paperThemeID = PaperTheme.morningAir.rawValue

        let data = try encoder().encode(state)
        let decoded = try decoder().decode(WishGroveState.self, from: data)

        XCTAssertEqual(decoded.paperTheme, .morningAir)
    }

    func testUnknownPaperIDFallsBackToSage() {
        XCTAssertEqual(PaperTheme(storedID: nil), .sage)
        XCTAssertEqual(PaperTheme(storedID: ""), .sage)
        XCTAssertEqual(PaperTheme(storedID: "navy"), .sage)
        XCTAssertEqual(PaperTheme(storedID: "warmLinen"), .warmLinen)
    }

    func testOnlySageIsFree() {
        XCTAssertFalse(PaperTheme.sage.requiresPro)
        XCTAssertTrue(PaperTheme.warmLinen.requiresPro)
        XCTAssertTrue(PaperTheme.morningAir.requiresPro)
    }

    func testPaperChoiceDoesNotTouchRecordedContent() throws {
        var state = WishGroveState(createdAt: Date(timeIntervalSince1970: 1_800_000_000))
        _ = try RecordEngine.saveWish(
            text: "Saw the first snow.",
            moodPrimary: nil,
            moodSecondary: nil,
            promptID: nil,
            now: Date(timeIntervalSince1970: 1_800_000_000),
            calendar: Calendar(identifier: .gregorian),
            state: &state
        )
        let before = state.entries

        state.paperThemeID = PaperTheme.warmLinen.rawValue

        XCTAssertEqual(state.entries, before)
        XCTAssertEqual(state.paperTheme, .warmLinen)
    }
}
