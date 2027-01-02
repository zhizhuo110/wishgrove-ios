import Foundation

/// R11：写叶时「完成」操作的可用模式。
/// - `doneAvailable`：当天可以直接标记完成/成真。
/// - `waitForLater`：先写下愿望，完成状态留到之后的回访再处理（C5）。
public enum CompletionMode: String, Codable, Equatable, Sendable {
    case doneAvailable
    case waitForLater
}
