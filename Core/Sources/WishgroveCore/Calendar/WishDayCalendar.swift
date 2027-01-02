import Foundation

/// Wishgrove 的逻辑日界固定为本地时间 04:00。
/// 自然日期负责季节、跨年和“去年今天”；有效记录日负责成长计数。
public enum WishDayCalendar {
    public static let boundaryHour = 4
    public static let backfillWindowInclusive = 7

    private static let dayKeyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    /// 返回给定时间所属逻辑日的 04:00 起点。
    public static func logicalDayStart(for date: Date, calendar: Calendar = .current) -> Date {
        let hour = calendar.component(.hour, from: date)
        let shiftedDate = hour < boundaryHour
            ? calendar.date(byAdding: .day, value: -1, to: date) ?? date
            : date

        return calendar.date(
            bySettingHour: boundaryHour,
            minute: 0,
            second: 0,
            of: shiftedDate
        ) ?? shiftedDate
    }

    /// 逻辑日键，格式为 yyyy-MM-dd。
    public static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let start = logicalDayStart(for: date, calendar: calendar)
        let components = calendar.dateComponents([.year, .month, .day], from: start)
        return String(
            format: "%04d-%02d-%02d",
            components.year ?? 1970,
            components.month ?? 1,
            components.day ?? 1
        )
    }

    /// 记录年按逻辑日期的年份切换；1 月 1 日 00:00–03:59 仍属于上一记录年。
    public static func recordYear(for date: Date, calendar: Calendar = .current) -> Int {
        let start = logicalDayStart(for: date, calendar: calendar)
        return calendar.component(.year, from: start)
    }

    /// 某个记录年包含的逻辑日总数（平年 365、闰年 366）。
    /// 04:00 日界不改变一年内的日期数量，直接按公历年份计算。
    public static func daysInRecordYear(_ year: Int, calendar: Calendar = .current) -> Int {
        var components = DateComponents()
        components.year = year
        components.month = 1
        components.day = 1
        guard let janFirst = calendar.date(from: components),
              let range = calendar.range(of: .day, in: .year, for: janFirst)
        else {
            return 365
        }
        return range.count
    }

    public static func isSameLogicalDay(_ lhs: Date, _ rhs: Date, calendar: Calendar = .current) -> Bool {
        dayKey(for: lhs, calendar: calendar) == dayKey(for: rhs, calendar: calendar)
    }

    /// R02/F08：当前逻辑日 D 可补记的历史日 `D−7...D−1`，按时间升序。
    /// 1 月初会自然返回上一记录年的 12 月末日期。
    public static func backfillRange(
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> [String] {
        let currentKey = dayKey(for: now, calendar: calendar)
        guard let currentNoon = noonDate(from: currentKey, calendar: calendar) else { return [] }

        return (1...backfillWindowInclusive).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: currentNoon) else {
                return nil
            }
            return dayKey(for: date, calendar: calendar)
        }
    }

    /// 判断目标日是否为当前逻辑日之前、7 个逻辑日窗口内的可补记日期。
    /// 当天的正常写入不算补记。
    public static func canBackfill(
        dayKey targetKey: String,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Bool {
        backfillRange(now: now, calendar: calendar).contains(targetKey)
    }

    public static func isFutureLogicalDay(
        _ targetKey: String,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Bool {
        guard let targetNoon = noonDate(from: targetKey, calendar: calendar),
              let currentNoon = noonDate(from: dayKey(for: now, calendar: calendar), calendar: calendar)
        else { return false }
        return targetNoon > currentNoon
    }

    /// 把 yyyy-MM-dd 转成该日中午，避免 DST 午夜偏移影响日差计算。
    public static func noonDate(from key: String, calendar: Calendar = .current) -> Date? {
        guard let parsed = dayKeyFormatter.date(from: key) else { return nil }
        var components = calendar.dateComponents([.year, .month, .day], from: parsed)
        components.hour = 12
        components.minute = 0
        components.second = 0
        return calendar.date(from: components)
    }
}
