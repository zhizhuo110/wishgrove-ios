import Foundation

/// 纸色主题。默认 Sage 免费；其余为主题型 Pro 权益。
/// 注意：纸色只改变屏底色，不改变树、叶、果、成长阶段、历史或树种解锁。
public enum PaperTheme: String, Codable, Equatable, Sendable, CaseIterable {
    case sage
    case warmLinen
    case morningAir

    public static let defaultTheme: PaperTheme = .sage

    /// 宽松解析：nil、空串或未知 id 一律回落到默认 Sage，保证旧文档与手改 JSON 都能打开。
    public init(storedID: String?) {
        guard let storedID, let theme = PaperTheme(rawValue: storedID) else {
            self = .defaultTheme
            return
        }
        self = theme
    }

    public var displayName: String {
        switch self {
        case .sage: return "Sage Paper"
        case .warmLinen: return "Warm Linen"
        case .morningAir: return "Morning Air"
        }
    }

    public var summary: String {
        switch self {
        case .sage: return "Soft green paper"
        case .warmLinen: return "Warm paper tone"
        case .morningAir: return "Clear pale blue"
        }
    }

    /// Sage 是默认纸色，免费；其余需要 Pro。
    public var requiresPro: Bool {
        self != .defaultTheme
    }
}
