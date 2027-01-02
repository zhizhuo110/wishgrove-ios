import SwiftUI

struct WishEditorSheet: View {
    @ObservedObject var model: AppModel
    @Environment(\.dismiss) private var dismiss

    @State private var draft: String
    @State private var mood: String
    @FocusState private var isTextFocused: Bool

    private var isEditingExisting: Bool { model.todayEntry != nil }

    init(model: AppModel) {
        self.model = model
        _draft = State(initialValue: model.todayDraftText())
        _mood = State(initialValue: model.todayDraftMood())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule()
                .fill(WGTheme.inkLight.opacity(0.25))
                .frame(width: 44, height: 4)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 14)

            Text("Today's wish")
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
            // 仅新记录写草稿；编辑已有记录时取消即放弃本次修改，不制造覆盖草稿。
            guard !isEditingExisting else { return }
            model.saveTodayDraft(text: newValue, mood: mood)
        }
        .onChange(of: mood) { newValue in
            guard !isEditingExisting else { return }
            model.saveTodayDraft(text: draft, mood: newValue)
        }
    }

    private var editorField: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topLeading) {
                if draft.isEmpty {
                    Text("What do you want to remember about today?")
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
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "MMMM d · EEEE"
        return formatter.string(from: model.todayDate)
    }

    private func save() {
        guard !trimmedDraft.isEmpty else {
            model.saveErrorMessage = "Write a few words before hanging this leaf."
            return
        }

        if model.saveTodayWish(trimmedDraft, moodPrimary: mood) {
            dismiss()
        }
    }
}
