import Foundation

// 无完整 Xcode/XCTest 环境下的最小运行时冒烟：直接验证 M1 黄金状态机。
var calendar = Calendar(identifier: .gregorian)
calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!

func makeDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
    calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
}

let now = makeDate(2026, 12, 30, 10, 0)
var state = WishGroveState(createdAt: now)

let today = try RecordEngine.saveWish(text: "Today's wish", now: now, calendar: calendar, state: &state)
try RecordEngine.addTimelineEvent(type: .done, entryID: today.id, now: now, state: &state)
_ = try RecordEngine.saveWish(text: "Edited wish", now: now, calendar: calendar, state: &state)

let backfilled = try RecordEngine.saveWish(
    text: "Backfilled wish",
    logicalDate: "2026-12-23",
    now: now,
    calendar: calendar,
    state: &state
)

assert(RecordEngine.recordedDayCount(year: 2026, in: state) == 2)
assert(RecordEngine.lifetimeRecordedDayCount(in: state) == 2)
assert(RecordEngine.currentStage(in: state, now: now, calendar: calendar) == .t1)
assert(backfilled.isBackfilled)
assert((try? RecordEngine.setFruit(.solid, entryID: backfilled.id, now: now, state: &state)) == nil)

try RecordEngine.deleteEntry(id: today.id, now: now, state: &state)
assert(RecordEngine.recordedDayCount(year: 2026, in: state) == 1)

let january = makeDate(2027, 1, 3, 10, 0)
let oldYear = try RecordEngine.saveWish(
    text: "Previous year",
    logicalDate: "2026-12-30",
    now: january,
    calendar: calendar,
    state: &state
)
assert(oldYear.recordYear == 2026)
assert(RecordEngine.recordedDayCount(year: 2027, in: state) == 0)
assert(TreeStage.stage(forRecordedDayCount: 8) == .t1b)
assert(Species.pine.isUnlocked(lifetimeRecordedDays: 90))

let store = JSONWishStore(fileURL: FileManager.default.temporaryDirectory.appendingPathComponent("wishgrove-smoke-\(UUID().uuidString).json"))
try store.save(state)
let loaded = store.load(createdAt: now)
assert(loaded.entries.count == state.entries.count)

// 纸色：旧文档回落 Sage、选择可落盘、且不动记录
assert(PaperTheme(storedID: nil) == .sage)
assert(PaperTheme(storedID: "navy") == .sage)
assert(PaperTheme(storedID: "warmLinen") == .warmLinen)
assert(!PaperTheme.sage.requiresPro && PaperTheme.morningAir.requiresPro)
let recordedBeforePaperChange = loaded.entries
state.paperThemeID = PaperTheme.warmLinen.rawValue
try store.save(state)
let reloaded = store.load(createdAt: now)
assert(reloaded.paperTheme == .warmLinen)
assert(reloaded.entries == recordedBeforePaperChange)

// 模拟杀进程后重开：换一个新 Store 实例读同一个文件
let relaunched = JSONWishStore(fileURL: store.fileURL).load(createdAt: now)
assert(relaunched.entries.count == state.entries.count)
assert(relaunched.paperTheme == .warmLinen)
assert(!relaunched.entries.isEmpty)

// 树种：门槛解锁、换树不动记录、已选树种不会因删记录被锁在外面
var speciesState = WishGroveState(createdAt: now)
var cursor = makeDate(2026, 1, 1, 10, 0)
for index in 0..<95 {
    let key = WishDayCalendar.dayKey(for: cursor, calendar: calendar)
    speciesState.entries.append(
        WishEntry(
            logicalDate: key,
            recordYear: Int(key.prefix(4)) ?? 2026,
            createdAt: cursor,
            updatedAt: cursor,
            wishText: "Day \(index + 1)",
            fruitState: .none
        )
    )
    cursor = calendar.date(byAdding: .day, value: 1, to: cursor)!
}
assert(RecordEngine.unlockedSpecies(in: speciesState) == [.oak, .cherry, .pine])
assert((try? RecordEngine.selectSpecies(.olive, in: &speciesState)) == nil)
assert((try? RecordEngine.selectSpecies(.pine, in: &speciesState)) != nil)
assert(speciesState.species == .pine)
assert(RecordEngine.recordedDayCount(year: 2026, in: speciesState) == 95)
assert(RecordEngine.growthStage(in: speciesState, now: now, calendar: calendar) == .bare4)
assert(RecordEngine.currentStage(in: speciesState, now: now, calendar: calendar) == .t4)
speciesState.selectedSpeciesID = "baobab"
assert(speciesState.species == .oak)

print("Wishgrove runtime smoke passed.")

// 叶位：写上就挂在首片空位，改位只允许一次，闰年 366
var slotState = WishGroveState(createdAt: Date())
let slotFirst = try RecordEngine.saveWish(text: "smoke leaf 1", state: &slotState)
assert(slotFirst.slotIndex == 1, "first wish should take slot 1")
let slotMoved = try RecordEngine.assignSlot(120, to: slotFirst.id, state: &slotState)
assert(slotMoved.slotIndex == 120, "slot reassign failed")
do {
    _ = try RecordEngine.assignSlot(121, to: slotFirst.id, state: &slotState)
    assertionFailure("second reassign must be rejected")
} catch {
    assert((error as? RecordError) == .slotChangeLimitReached, "wrong error \(error)")
}
assert(LeafSlotRules.dayCount(forRecordYear: 2028) == 366, "leap year slot count")
assert(RecordEngine.freeSlotCount(recordYear: slotFirst.recordYear, in: slotState) == 364)

print("Wishgrove slot smoke passed.")
