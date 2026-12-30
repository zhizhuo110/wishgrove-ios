import Foundation
import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    @Published var state: WishGroveState
    @Published var saveErrorMessage: String?

    private let store = JSONWishStore()
    let calendar = Calendar.current

    init() {
        _state = Published(initialValue: store.load())
    }

    var currentYear: Int {
        RecordEngine.currentYear(in: state, calendar: calendar)
    }

    var recordedDays: Int {
        RecordEngine.recordedDayCount(year: currentYear, in: state)
    }

    var lifetimeDays: Int {
        RecordEngine.lifetimeRecordedDayCount(in: state)
    }

    var stage: TreeStage {
        RecordEngine.currentStage(in: state, calendar: calendar)
    }

    var species: Species {
        Species(rawValue: state.selectedSpeciesID ?? Species.oak.rawValue) ?? .oak
    }

    var todayKey: String {
        WishDayCalendar.dayKey(for: Date(), calendar: calendar)
    }

    var todayDate: Date {
        WishDayCalendar.noonDate(from: todayKey, calendar: calendar) ?? Date()
    }

    var todayEntry: WishEntry? {
        RecordEngine.activeEntry(on: todayKey, in: state)
    }

    @discardableResult
    func saveTodayWish(_ text: String) -> Bool {
        let existing = todayEntry
        do {
            _ = try RecordEngine.saveWish(
                text: text,
                moodPrimary: existing?.moodPrimary,
                moodSecondary: existing?.moodSecondary,
                promptID: existing?.promptID,
                now: Date(),
                calendar: calendar,
                state: &state
            )
            try store.save(state)
            saveErrorMessage = nil
            return true
        } catch {
            saveErrorMessage = Self.userFacingMessage(for: error)
            print("Wishgrove save failed: \(error)")
            return false
        }
    }

    private static func userFacingMessage(for error: Error) -> String {
        guard let recordError = error as? RecordError else {
            return "Couldn't save on this device. Please try again."
        }

        switch recordError {
        case .emptyWishText:
            return "Write a few words before hanging this leaf."
        case .futureDateNotWritable:
            return "You can't write a future day yet."
        case .backfillWindowExpired:
            return "That day is outside the 7-day backfill window."
        case .entryNotFound, .entryAlreadyDeleted:
            return "This entry is no longer available."
        case .backfilledEntriesDoNotGrantFruit:
            return "Backfilled days count as leaves, but don't grant fruit."
        }
    }
}
