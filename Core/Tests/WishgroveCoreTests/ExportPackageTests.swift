import XCTest
@testable import WishgroveCore

final class ExportPackageTests: XCTestCase {
    private var directory: URL!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("wishgrove-export-tests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: directory)
    }

    private func store() -> JSONWishStore {
        JSONWishStore(fileURL: directory.appendingPathComponent("state.json"))
    }

    func testExportPackageContainsMetadataAndFullState() throws {
        let calendar = Calendar(identifier: .gregorian)
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        var state = WishGroveState(createdAt: now)
        _ = try RecordEngine.saveWish(text: "Keep this sentence.", now: now, calendar: calendar, state: &state)
        state.appSettings.appLockEnabled = true
        state.speciesEntitlement.unlockedSpeciesIDs = [Species.oak.rawValue, Species.pine.rawValue]

        let exportedAt = Date(timeIntervalSince1970: 1_800_000_300)
        let data = try store().exportPackageData(from: state, exportedAt: exportedAt)

        let json = try XCTUnwrap(
            try JSONSerialization.jsonObject(with: data) as? [String: Any]
        )
        XCTAssertEqual(json["appID"] as? String, "com.zhizhuo.wishgrove")
        XCTAssertEqual(json["formatVersion"] as? Int, 1)
        XCTAssertNotNil(json["exportedAt"])
        XCTAssertEqual(json["schemaVersion"] as? Int, state.schemaVersion)
        XCTAssertNotNil(json["entries"])
        XCTAssertNotNil(json["appSettings"])
        XCTAssertNotNil(json["speciesEntitlement"])

        let decoded = try store().decodeImportableState(from: data)
        XCTAssertEqual(decoded.entries.first?.wishText, "Keep this sentence.")
        XCTAssertTrue(decoded.appSettings.appLockEnabled)
        XCTAssertEqual(
            decoded.speciesEntitlement.unlockedSpeciesIDs,
            state.speciesEntitlement.unlockedSpeciesIDs
        )
    }

    func testImportDecoderAcceptsLegacyRawState() throws {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        var state = WishGroveState(createdAt: now)
        _ = try RecordEngine.saveWish(text: "Old export", now: now, state: &state)

        let rawData = try store().exportData(from: state)
        let decoded = try store().decodeImportableState(from: rawData)

        XCTAssertEqual(decoded.entries.first?.wishText, "Old export")
    }
}
