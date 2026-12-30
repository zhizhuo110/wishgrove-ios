import Foundation

/// 当前记录年的手绘阶段。阈值只读取该年有效记录日，不随自然时间自动推进。
public enum TreeStage: String, Codable, Equatable, Sendable, CaseIterable {
    case t1
    case t1b
    case t2
    case t3
    case t4

    public static func stage(forRecordedDayCount count: Int) -> TreeStage {
        let n = max(0, count)
        switch n {
        case 0...7:
            return .t1
        case 8...30:
            return .t1b
        case 31...90:
            return .t2
        case 91...240:
            return .t3
        default:
            // 闰年最多 366 个逻辑日；超过单年上限时仍停留在最终手绘形态。
            return .t4
        }
    }
}
