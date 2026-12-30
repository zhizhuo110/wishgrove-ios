import Foundation

public enum TimelineEventType: String, Codable, Equatable, Sendable {
    case wake
    case sleep
    case done
    case achieved
    case note
}

public struct TimelineEvent: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var entryID: UUID
    public var type: TimelineEventType
    public var text: String?
    public var occurredAt: Date
    public var createdAt: Date
    public var updatedAt: Date
    public var deletedAt: Date?

    public init(
        id: UUID = UUID(),
        entryID: UUID,
        type: TimelineEventType,
        text: String? = nil,
        occurredAt: Date,
        createdAt: Date,
        updatedAt: Date,
        deletedAt: Date? = nil
    ) {
        self.id = id
        self.entryID = entryID
        self.type = type
        self.text = text
        self.occurredAt = occurredAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
    }
}
