import Foundation
import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    @Published var state: WishGroveState
    @Published var saveErrorMessage: String?
    @Published var paperErrorMessage: String?
    @Published var speciesErrorMessage: String?

    /// 仅本次查看用的纸色预览；不会写入文档，退出纸色页即丢弃。
    @Published var previewPaperTheme: PaperTheme?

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
        state.species
    }

    var unlockedSpecies: [Species] {
        RecordEngine.unlockedSpecies(in: state)
    }

    func isSpeciesUnlocked(_ species: Species) -> Bool {
        species == self.species || species.isUnlocked(lifetimeRecordedDays: lifetimeDays)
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

    // MARK: - Leaves on slots

    /// 当年已落位的叶：叶位序号 + 是否今天。
    struct HangingLeaf: Identifiable {
        let id: UUID
        let slot: Int
        let isToday: Bool
    }

    var currentYearSlots: [HangingLeaf] {
        let year = currentYear
        return state.entries
            .filter { $0.recordYear == year && $0.deletedAt == nil }
            .compactMap { entry in
                guard let slot = entry.slotIndex else { return nil }
                return HangingLeaf(id: entry.id, slot: slot, isToday: entry.logicalDate == todayKey)
            }
            .sorted { $0.slot < $1.slot }
    }

    var occupiedLeafCount: Int {
        currentYearSlots.count
    }

    var recommendedSlot: Int? {
        RecordEngine.firstFreeSlot(recordYear: currentYear, in: state)
    }

    var freeSlotCount: Int {
        RecordEngine.freeSlotCount(recordYear: currentYear, in: state)
    }

    var yearDayCount: Int {
        LeafSlotRules.dayCount(forRecordYear: currentYear, calendar: calendar)
    }

    @discardableResult
    func moveLeaf(entryID: UUID, to slot: Int) -> Bool {
        do {
            try RecordEngine.assignSlot(slot, to: entryID, state: &state)
            try store.save(state)
            saveErrorMessage = nil
            return true
        } catch {
            saveErrorMessage = Self.userFacingMessage(for: error)
            return false
        }
    }

    // MARK: - Paper theme

    var paperTheme: PaperTheme {
        state.paperTheme
    }

    /// 屏幕上实际绘制的纸色：预览优先，其次用户已保存的选择。
    var displayedPaperTheme: PaperTheme {
        previewPaperTheme ?? state.paperTheme
    }

    var isProEntitled: Bool {
        ProEntitlement.isEntitled
    }

    func canKeep(_ theme: PaperTheme) -> Bool {
        !theme.requiresPro || isProEntitled
    }

    /// 保存纸色。Pro 纸色在未解锁时直接拒绝，不落盘，只允许预览。
    @discardableResult
    func keepPaperTheme(_ theme: PaperTheme) -> Bool {
        guard canKeep(theme) else {
            paperErrorMessage = "\(theme.displayName) is a Pro paper theme."
            return false
        }

        let previousID = state.paperThemeID
        state.paperThemeID = theme.rawValue
        do {
            try store.save(state)
            previewPaperTheme = nil
            paperErrorMessage = nil
            return true
        } catch {
            state.paperThemeID = previousID
            paperErrorMessage = "Couldn't save the paper on this device. Please try again."
            print("Wishgrove paper save failed: \(error)")
            return false
        }
    }

    func startPaperPreview(_ theme: PaperTheme) {
        previewPaperTheme = theme
        paperErrorMessage = nil
    }

    func clearPaperPreview() {
        previewPaperTheme = nil
    }

    // MARK: - Species

    /// 换树种只改形态；未解锁的树种直接拒绝并给出所需天数，不落盘。
    @discardableResult
    func selectSpecies(_ species: Species) -> Bool {
        guard isSpeciesUnlocked(species) else {
            speciesErrorMessage = "Unlocks at \(species.requiredLifetimeDays) recorded days."
            return false
        }

        let previousID = state.selectedSpeciesID
        do {
            try RecordEngine.selectSpecies(species, in: &state)
            try store.save(state)
            speciesErrorMessage = nil
            return true
        } catch {
            state.selectedSpeciesID = previousID
            speciesErrorMessage = "Couldn't change the tree on this device. Please try again."
            print("Wishgrove species save failed: \(error)")
            return false
        }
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
        case .speciesLocked:
            return "That tree isn't unlocked yet."
        case .slotOutOfRange:
            return "That leaf spot isn't on this year's tree."
        case .slotOccupied:
            return "A leaf is already there. Pick an empty spot."
        case .slotChangeLimitReached:
            return "This leaf has already been moved once."
        case .fruitTransitionInvalid:
            return "This fruit can't be changed after it's set."
        case .firstRunExemptionAlreadyUsed:
            return "The first tree choice can only be changed during onboarding."
        }
    }
}
