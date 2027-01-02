import SwiftUI

struct WishEditorSheet: View {
    @ObservedObject var model: AppModel
    @Environment(\.dismiss) private var dismiss

    /// 正在写入的逻辑日；nil 表示今天。历史日为补记（R02/F08）。
    let targetKey: String
    /// 保存成功后的额外路由（如补记保存后打开该日详情）。
    var onSaved: ((String) -> Void)?

    @State private var draft: String
    @State private var mood: String
    @State private var waitForLater: Bool
    @FocusState private var isTextFocused: Bool

    private var existingEntry: WishEntry? { model.entry(on: targetKey) }
    private var isEditingExisting: Bool { existingEntry != nil }
    private var isBackfill: Bool {
        targetKey != model.todayKey || (existingEntry?.isBackfilled ?? false)
    }

    init(
        model: AppModel,
        targetKey: String? = nil,
        onSaved: ((String) -> Void)? = nil
    ) {
        self.model = model
        let key = targetKey ?? model.todayKey
        self.targetKey = key
        self.onSaved = onSaved
        _draft = State(initialValue: model.draftText(for: key))
        _mood = State(initialValue: model.draftMood(for: key))
        _waitForLater = State(
            initialValue: model.entry(on: key)?.completionMode == .waitForLater
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule()
                .fill(WGTheme.inkLight.opacity(0.25))
                .frame(width: 44, height: 4)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 14)

            Text(isBackfill ? "A later leaf" : "Today's wish")
                .font(WGTheme.title(24))
                .foregroundStyle(WGTheme.inkLight)

            Text(dateText)
                .font(WGTheme.body(12))
                .foregroundStyle(WGTheme.secondaryInkLight)
                .padding(.top, 4)
                .padding(.bottom, 18)

            editorField

            MoodPickerRow(mood: $mood)
                .padding(.top, 16)

            if isBackfill {
                // F08：补记可写叶，但不参与 Done/成真。
                Text("Written later · backfilled leaves don't grow fruit.")
                    .font(WGTheme.body(12))
                    .foregroundStyle(WGTheme.secondaryInkLight)
                    .padding(.top, 14)
            } else {
                completionToggle
                    .padding(.top, 14)
            }

            if let errorMessage = model.saveErrorMessage {
                Text(errorMessage)
                    .font(WGTheme.body(12))
                    .foregroundStyle(WGTheme.secondaryInkLight)
                    .padding(.top, 10)
            }

            Spacer(minLength: 18)

            Button {
                save()
            } label: {
                Text("Hang it up")
            }
            .buttonStyle(WGPrimaryButtonStyle())
            .disabled(trimmedDraft.isEmpty)
            .opacity(trimmedDraft.isEmpty ? 0.42 : 1)
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 24)
        .background(WGTheme.cardLight.ignoresSafeArea())
        .onAppear {
            guard !isEditingExisting else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                isTextFocused = true
            }
        }
        .onChange(of: draft) { newValue in
            guard !isEditingExisting else { return }
            model.saveDraft(text: newValue, mood: mood, for: targetKey)
        }
        .onChange(of: mood) { newValue in
            guard !isEditingExisting else { return }
            model.saveDraft(text: draft, mood: newValue, for: targetKey)
        }
    }

    /// F06：手写愿望默认可当天 Done；这里只提供 spec 命名的 Wait for later 切换。
    private var completionToggle: some View {
        Button {
            waitForLater.toggle()
        } label: {
            HStack(spacing: 9) {
                Image(systemName: waitForLater ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 17, weight: .regular))
                    .foregroundStyle(WGTheme.inkLight)

                Text("Wait for later")
                    .font(WGTheme.body(13))
                    .foregroundStyle(WGTheme.inkLight)

                Spacer()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(waitForLater ? [.isSelected] : [])
    }

    private var editorField: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topLeading) {
                if draft.isEmpty {
                    Text("What do you want to remember about this day?")
                        .font(WGTheme.body(15))
                        .foregroundStyle(WGTheme.inkLight.opacity(0.32))
                        .padding(.top, 10)
                        .allowsHitTesting(false)
                }

                TextField("", text: $draft, axis: .vertical)
                    .font(WGTheme.body(15))
                    .foregroundStyle(WGTheme.inkLight)
                    .focused($isTextFocused)
                    .lineLimit(2...6)
                    .padding(.vertical, 10)
            }

            Rectangle()
                .fill(WGTheme.inkLight.opacity(0.72))
                .frame(height: 2)
        }
        .frame(minHeight: 72, alignment: .top)
    }

    private var trimmedDraft: String {
        draft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var dateText: String {
        guard let date = WishDayCalendar.noonDate(from: targetKey, calendar: Calendar.current) else {
            return targetKey
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "MMMM d · EEEE"
        return formatter.string(from: date)
    }

    private func save() {
        guard !trimmedDraft.isEmpty else {
            model.saveErrorMessage = "Write a few words before hanging this leaf."
            return
        }

        let mode: CompletionMode = isBackfill ? .doneAvailable
            : (waitForLater ? .waitForLater : .doneAvailable)
        if model.saveWish(
            trimmedDraft,
            moodPrimary: mood,
            completionMode: mode,
            logicalDate: targetKey
        ) {
            onSaved?(targetKey)
            dismiss()
        }
    }
}
