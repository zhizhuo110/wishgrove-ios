import Foundation

/// 当年生长阶段（v9.31 R01 唯一口径）。
///
/// 阈值只看**当前记录年的有效记录日数**，不随自然时间推进：
/// `0–5=seedling`、`6–12=bare2Small`、`13–30=bare2Grown`、
/// `31–90=bare3`、`91..(daysInYear-1)=bare4`、
/// 达到 `daysInYear` 条有效记录才是 `full`。
///
/// `bare2Small` / `bare2Grown` 共用同一档 `bare2` 骨架，
/// 二者的差异是档内连续缩放与叶片尺寸，不是两套美术资源。
public enum GrowthStage: String, Codable, Equatable, Sendable, CaseIterable {
    case seedling
    case bare2Small
    case bare2Grown
    case bare3
    case bare4
    case full

    /// 按当年有效记录日数与该记录年总天数计算阶段。
    /// - Parameters:
    ///   - recordedDays: 当前记录年未删除的有效记录日数（同日编辑不重复计数）。
    ///   - daysInYear: 该记录年的逻辑日总数（平年 365、闰年 366）。
    public static func stage(recordedDays rawCount: Int, daysInYear: Int) -> GrowthStage {
        let n = max(0, rawCount)
        let total = max(1, daysInYear)

        if n >= total { return .full }

        switch n {
        case 0...5:
            return .seedling
        case 6...12:
            return .bare2Small
        case 13...30:
            return .bare2Grown
        case 31...90:
            return .bare3
        default:
            // 91...(daysInYear - 1)
            return .bare4
        }
    }
}

public extension GrowthStage {
    /// 映射到 M1 实际入包的四档骨架资源。
    /// `bare2Small` / `bare2Grown` 共用 `bare2`，`bare4` 与 `full` 共用满枝骨架，
    /// 满年的差异只由叶层密度（365/366 片）承担。
    var artStage: TreeStage {
        switch self {
        case .seedling:
            return .t1
        case .bare2Small, .bare2Grown:
            return .t1b
        case .bare3:
            return .t2
        case .bare4, .full:
            return .t4
        }
    }
}
