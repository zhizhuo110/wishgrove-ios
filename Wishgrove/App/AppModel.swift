import Foundation
import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    @Published var state: WishGroveState

    private let store = JSONWishStore()
    private let calendar = Calendar.current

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

    var todayEntry: WishEntry? {
        RecordEngine.activeEntry(on: todayKey, in: state)
    }

    func saveTodayWish(_ text: String) {
        do {
            _ = try RecordEngine.saveWish(
                text: text,
                now: Date(),
                calendar: calendar,
                state: &state
            )
            persist()
        } catch {
            // M1.1 会把错误接到温和的内联提示；核心规则不允许空愿望或越窗写入。
            print("Wishgrove save failed: \(error)")
        }
    }

    private func persist() {
        do {
            try store.save(state)
        } catch {
            print("Wishgrove persist failed: \(error)")
        }
    }
}
