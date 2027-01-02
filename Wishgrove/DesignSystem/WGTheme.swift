import SwiftUI

enum WGTheme {
    // MARK: - Light paper themes (v9.16)
    static let paperLight = Color(red: 0xE8 / 255, green: 0xEF / 255, blue: 0xE3 / 255)
    static let secondaryPaperLight = Color(red: 0xDD / 255, green: 0xE8 / 255, blue: 0xD6 / 255)
    static let cardLight = Color(red: 0xFC / 255, green: 0xFD / 255, blue: 0xF8 / 255)
    static let inkLight = Color(red: 0x14 / 255, green: 0x12 / 255, blue: 0x0F / 255)
    static let secondaryInkLight = Color(red: 0x4C / 255, green: 0x4F / 255, blue: 0x52 / 255)
    static let gold = Color(red: 0xC9 / 255, green: 0xA2 / 255, blue: 0x27 / 255)
    static let leaf = Color(red: 0x8F / 255, green: 0xA8 / 255, blue: 0x51 / 255)
    /// 低饱和砖红，仅用于不可逆删除操作。
    static let danger = Color(red: 0x9E / 255, green: 0x3B / 255, blue: 0x33 / 255)

    // Pro paper themes. M1 exposes the default Sage canvas plus previews of the
    // two approved alternatives; the paywall decides whether they can be kept.
    static let warmLinenLight = Color(red: 0xF4 / 255, green: 0xEE / 255, blue: 0xE4 / 255)
    static let morningAirLight = Color(red: 0xE6 / 255, green: 0xF2 / 255, blue: 0xF7 / 255)

    /// 纸色只决定屏底，卡片与墨色在所有纸色上保持一致。
    static func paper(for theme: PaperTheme) -> Color {
        switch theme {
        case .sage: return paperLight
        case .warmLinen: return warmLinenLight
        case .morningAir: return morningAirLight
        }
    }

    // MARK: - Dark
    static let paperDark = Color(red: 0x1B / 255, green: 0x24 / 255, blue: 0x30 / 255)
    static let secondaryPaperDark = Color(red: 0x22 / 255, green: 0x2C / 255, blue: 0x3A / 255)
    static let cardDark = Color(red: 0x26 / 255, green: 0x31 / 255, blue: 0x3F / 255)
    static let inkDark = Color(red: 0xED / 255, green: 0xE9 / 255, blue: 0xE1 / 255)

    // M1 暂用系统衬线保证无字体文件时可编译；Newsreader 字体入包后替换为 custom。
    static func title(_ size: CGFloat = 24) -> Font {
        .system(size: size, weight: .regular, design: .serif)
    }

    static func body(_ size: CGFloat = 14) -> Font {
        .system(size: size, weight: .regular, design: .default)
    }
}
