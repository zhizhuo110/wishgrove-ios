import Foundation

/// 一年预置的叶位表口径：叶位按当年天数生成（365，闰年 366），与具体日期解耦。
/// 用户挂叶时从剩余空位里自选，同一棵树同一年内一个叶位只挂一片叶。
public enum LeafSlotRules {
    /// 允许用户自己改一次叶位；第二次起需要删掉原记录重写。
    public static let maxSlotChanges = 1

    public static func dayCount(forRecordYear year: Int, calendar: Calendar = .current) -> Int {
        var comps = DateComponents()
        comps.year = year
        comps.month = 1
        comps.day = 1
        guard let firstDay = calendar.date(from: comps),
              let range = calendar.range(of: .day, in: .year, for: firstDay)
        else {
            return 365
        }
        return range.count
    }

    public static func slotRange(forRecordYear year: Int, calendar: Calendar = .current) -> ClosedRange<Int> {
        1...dayCount(forRecordYear: year, calendar: calendar)
    }

    public static func isValidSlot(_ slot: Int, forRecordYear year: Int, calendar: Calendar = .current) -> Bool {
        slotRange(forRecordYear: year, calendar: calendar).contains(slot)
    }
}
