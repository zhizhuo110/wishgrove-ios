import Foundation

/// R10：树种选择与解锁缓存。
/// 解锁真相由终身有效记录日计算（`RecordEngine`），这里的数组与天数只是缓存，
/// 用于设置页/首启展示；`firstRunExemptionUsed` 记录 W1 的一次性选树豁免是否已消耗。
public struct SpeciesEntitlement: Codable, Equatable, Sendable {
    public var selectedSpeciesID: String?
    public var unlockedSpeciesIDs: [String]
    public var lifetimeRecordedDayCountCache: Int
    public var firstRunExemptionUsed: Bool

    public init(
        selectedSpeciesID: String? = Species.oak.rawValue,
        unlockedSpeciesIDs: [String] = [],
        lifetimeRecordedDayCountCache: Int = 0,
        firstRunExemptionUsed: Bool = false
    ) {
        self.selectedSpeciesID = selectedSpeciesID
        self.unlockedSpeciesIDs = unlockedSpeciesIDs
        self.lifetimeRecordedDayCountCache = lifetimeRecordedDayCountCache
        self.firstRunExemptionUsed = firstRunExemptionUsed
    }
}
