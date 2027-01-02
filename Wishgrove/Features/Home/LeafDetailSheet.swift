import SwiftUI

/// C4 叶正面：日期 / 心情 / 愿望原文 + 结果操作（F06/F07/F08）。
/// 时间轴背面（C5）依赖 wake/sleep 等事件，M1 尚无写入来源，暂不做翻页。
struct LeafDetailSheet: View {
    @ObservedObject var model: AppModel
    let entryID: UUID
    var onEdit: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var showsDeleteConfirmation = false
    @State private var isDeleting = false

    private var entry: WishEntry? {
        model.state.entries.first { $0.id == entryID && $0.deletedAt == nil }
    }

    var body: some View {
        Group {
            if let entry {
                content(for: entry)
            } else {
                Color.clear.onAppear { dismiss() }
            }
        }
    }

    private func content(for entry: WishEntry) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule()
                .fill(WGTheme.inkLight.opacity(0.25))
                .frame(width: 44, height: 4)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 14)

            Text(dateText(entry.logicalDate))
                .font(WGTheme.body(12))
                .foregroundStyle(WGTheme.secondaryInkLight)

            HStack(spacing: 7) {
                Circle()
                    .fill(WishMood.color(entry.moodPrimary ?? "Okay"))
                    .frame(width: 10, height: 10)
                Text(entry.moodPrimary ?? "Okay")
                    .font(WGTheme.body(12))
                    .foregroundStyle(WGTheme.secondaryInkLight)

                if entry.isBackfilled {
                    Text("·")
                        .foregroundStyle(WGTheme.secondaryInkLight)
                    Text("Written later")
                        .font(WGTheme.body(12))
                        .foregroundStyle(WGTheme.secondaryInkLight)
                }
            }
            .padding(.top, 6)

            ScrollView(.vertical, showsIndicators: false) {
                Text(entry.wishText)
                    .font(WGTheme.title(20))
                    .foregroundStyle(WGTheme.inkLight)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 18)
            }

            if let message = model.saveErrorMessage {
                Text(message)
                    .font(WGTheme.body(11))
                    .foregroundStyle(WGTheme.secondaryInkLight)
                    .padding(.bottom, 8)
            }

            fruitSection(for: entry)
                .padding(.top, 12)

            Button {
                dismiss()
                onEdit(entry.logicalDate)
            } label: {
                Text("Edit")
            }
            .buttonStyle(WGSecondaryButtonStyle())
            .padding(.top, 10)

            Button {
                showsDeleteConfirmation = true
            } label: {
                Text("Delete this leaf")
                    .font(WGTheme.body(12))
                    .foregroundStyle(WGTheme.secondaryInkLight)
                    .frame(maxWidth: .infinity)
                    .frame(height: 34)
            }
            .buttonStyle(.plain)
            .padding(.top, 2)
            .disabled(isDeleting)
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 24)
        .background(WGTheme.cardLight.ignoresSafeArea())
        .confirmationDialog(
            "Delete this leaf?",
            isPresented: $showsDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete leaf", role: .destructive) {
                delete()
            }
            Button("Keep it", role: .cancel) {}
        } message: {
            Text("This removes the wish, its fruit and related timeline notes from this device. The empty spot returns to the available leaf positions.")
        }
    }

    private func delete() {
        isDeleting = true
        if model.deleteEntry(entryID) {
            dismiss()
        } else {
            isDeleting = false
        }
    }

    // MARK: - Fruit actions

    @ViewBuilder
    private func fruitSection(for entry: WishEntry) -> some View {
        if entry.isBackfilled {
            // F08：补记不自动发果，M1 也不提供手动补标。
            Text("Backfilled leaves don't grow fruit.")
                .font(WGTheme.body(12))
                .foregroundStyle(WGTheme.secondaryInkLight)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            switch entry.fruitState {
            case .solid:
                fruitStatus(solid: true, text: "It happened.")
            case .light:
                VStack(spacing: 10) {
                    fruitStatus(solid: false, text: "Done")
                    actionButton("It happened", prominent: true) {
                        model.setFruit(.solid, for: entry.id)
                    }
                }
            case .none:
                if entry.completionMode == .waitForLater {
                    revisitSection(for: entry)
                } else {
                    HStack(spacing: 10) {
                        actionButton("Done", prominent: false) {
                            model.setFruit(.light, for: entry.id)
                        }
                        actionButton("It happened", prominent: true) {
                            model.setFruit(.solid, for: entry.id)
                        }
                    }
                }
            }
        }
    }

    /// C5 回访：Yes→实心果；small thing→浅金果；Not yet 不改状态。
    private func revisitSection(for entry: WishEntry) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Did it happen?")
                .font(WGTheme.body(14))
                .foregroundStyle(WGTheme.inkLight)

            actionButton("Yes, it happened", prominent: true) {
                if model.setFruit(.solid, for: entry.id) { dismiss() }
            }

            HStack(spacing: 10) {
                actionButton("Not yet", prominent: false) {
                    dismiss()
                }
                actionButton("Just a small thing", prominent: false) {
                    if model.setFruit(.light, for: entry.id) { dismiss() }
                }
            }
        }
    }

    private func fruitStatus(solid: Bool, text: String) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(WGTheme.gold.opacity(solid ? 1 : 0.35))
                .overlay(
                    Circle().stroke(WGTheme.gold, lineWidth: 1.6)
                )
                .frame(width: 14, height: 14)
            Text(text)
                .font(WGTheme.body(13))
                .foregroundStyle(WGTheme.inkLight)
            Spacer()
        }
        .padding(.vertical, 4)
    }

    private func actionButton(_ title: String, prominent: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(WGTheme.inkLight)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(prominent ? WGTheme.secondaryPaperLight : WGTheme.cardLight)
                .clipShape(Capsule())
                .overlay(
                    Capsule().stroke(WGTheme.inkLight, lineWidth: prominent ? 2.2 : 1.6)
                )
        }
        .buttonStyle(.plain)
    }

    private func dateText(_ key: String) -> String {
        guard let date = WishDayCalendar.noonDate(from: key, calendar: Calendar.current) else {
            return key
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "MMMM d, yyyy"
        return formatter.string(from: date)
    }
}
