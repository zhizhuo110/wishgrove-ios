import SwiftUI

enum WGTheme {
    static let paperLight = Color(red: 0xBE / 255, green: 0xD2 / 255, blue: 0xF3 / 255)
    static let secondaryPaperLight = Color(red: 0xDC / 255, green: 0xEA / 255, blue: 0xF7 / 255)
    static let cardLight = Color(red: 0xF4 / 255, green: 0xEF / 255, blue: 0xE3 / 255)
    static let inkLight = Color(red: 0x14 / 255, green: 0x12 / 255, blue: 0x0F / 255)
    static let secondaryInkLight = Color(red: 0x4C / 255, green: 0x4F / 255, blue: 0x52 / 255)
    static let gold = Color(red: 0xC9 / 255, green: 0xA2 / 255, blue: 0x27 / 255)

    static let paperDark = Color(red: 0x1B / 255, green: 0x24 / 255, blue: 0x30 / 255)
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
