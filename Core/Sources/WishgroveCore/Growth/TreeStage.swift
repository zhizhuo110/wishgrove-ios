import Foundation

/// 美术资源适配层（M1 四档骨架）。
///
/// 领域阈值以 `GrowthStage`（v9.31 R01）为准；本枚举只负责把阶段映射到
/// `oak-bare-1..4` 等素材名，不再自带旧阈值。`t3` 为旧资源档保留，
/// 新口径下 91 片起统一使用 `t4` 满枝骨架 + 叶层密度区分。
public enum TreeStage: String, Codable, Equatable, Sendable, CaseIterable {
    case t1
    case t1b
    case t2
    case t3
    case t4

    /// 兼容旧调用的资源映射：默认按平年 365 天计算。
    /// 需要闰年精度或 `full` 判定时，请使用 `GrowthStage.stage(recordedDays:daysInYear:)`。
    public static func stage(forRecordedDayCount count: Int) -> TreeStage {
        GrowthStage.stage(recordedDays: count, daysInYear: 365).artStage
    }
}
