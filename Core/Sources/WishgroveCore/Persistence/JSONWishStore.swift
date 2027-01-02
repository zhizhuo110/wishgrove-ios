import Foundation

/// 原子 JSON 本地存储。M1 先保证离线可用、可导出；iCloud/冲突两版在同步层接入。
public final class JSONWishStore {
    public let fileURL: URL

    private let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }()

    private let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    public init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            let directory = base.appendingPathComponent("Wishgrove", isDirectory: true)
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            self.fileURL = directory.appendingPathComponent("wishgrove-state.json")
        }
    }

    public func load(createdAt: Date = Date()) -> WishGroveState {
        guard let data = try? Data(contentsOf: fileURL),
              let state = try? decoder.decode(WishGroveState.self, from: data)
        else {
            return WishGroveState(createdAt: createdAt)
        }
        return state
    }

    public func save(_ state: WishGroveState) throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let data = try encoder.encode(state)
        try data.write(to: fileURL, options: [.atomic])
    }

    public func exportData(from state: WishGroveState) throws -> Data {
        try encoder.encode(state)
    }

    /// F29：带 appID、格式版本和导出时间的完整 JSON 备份。
    public func exportPackageData(
        from state: WishGroveState,
        exportedAt: Date = Date()
    ) throws -> Data {
        try encoder.encode(
            WishGroveExportPackage(exportedAt: exportedAt, state: state)
        )
    }

    /// 同时接受新版导出包和旧版直接导出的状态 JSON。
    public func decodeImportableState(from data: Data) throws -> WishGroveState {
        try decoder.decode(WishGroveExportPackage.self, from: data).state
    }

    /// U10：删除本机全部状态文件。文件不存在视为已清空；其他删除错误抛出，由 UI 保留内存数据。
    public func deleteAllData() throws {
        do {
            try FileManager.default.removeItem(at: fileURL)
        } catch let error as NSError where error.domain == NSCocoaErrorDomain && error.code == NSFileNoSuchFileError {
            return
        }
    }
}
