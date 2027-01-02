import Foundation

/// F29：JSON 导出包。
///
/// M1 没有独立的 yearStates/capsules/annualWishes 表；这些数据均包含在单一
/// `WishGroveState` 文档中。编码时把状态字段扁平展开到顶层，同时附加导出元数据，
/// 这样既保留完整可恢复性，也满足导出包可识别、可按 schema 迁移的要求。
public struct WishGroveExportPackage: Codable, Equatable, Sendable {
    public static let currentFormatVersion = 1
    public static let defaultAppID = "com.zhizhuo.wishgrove"

    public let appID: String
    public let formatVersion: Int
    public let exportedAt: Date
    public let state: WishGroveState

    public init(
        appID: String = WishGroveExportPackage.defaultAppID,
        formatVersion: Int = WishGroveExportPackage.currentFormatVersion,
        exportedAt: Date,
        state: WishGroveState
    ) {
        self.appID = appID
        self.formatVersion = formatVersion
        self.exportedAt = exportedAt
        self.state = state
    }

    private enum MetadataCodingKeys: String, CodingKey {
        case appID
        case formatVersion
        case exportedAt
    }

    public init(from decoder: Decoder) throws {
        let metadata = try decoder.container(keyedBy: MetadataCodingKeys.self)
        appID = try metadata.decodeIfPresent(String.self, forKey: .appID)
            ?? Self.defaultAppID
        formatVersion = try metadata.decodeIfPresent(Int.self, forKey: .formatVersion) ?? 1

        // 旧版本直接导出 WishGroveState 时没有 exportedAt；用文件内创建时间兜底。
        let decodedState = try WishGroveState(from: decoder)
        exportedAt = try metadata.decodeIfPresent(Date.self, forKey: .exportedAt)
            ?? decodedState.createdAt
        state = decodedState
    }

    public func encode(to encoder: Encoder) throws {
        // 先编码完整状态，再附加元数据；元数据键与状态 CodingKeys 不冲突。
        try state.encode(to: encoder)
        var container = encoder.container(keyedBy: MetadataCodingKeys.self)
        try container.encode(appID, forKey: .appID)
        try container.encode(formatVersion, forKey: .formatVersion)
        try container.encode(exportedAt, forKey: .exportedAt)
    }
}
