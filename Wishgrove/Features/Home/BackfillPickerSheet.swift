import SwiftUI

/// U09/R02：补记日期选择。只列 D−7...D−1；未来、超窗和今天都不在此页。
/// 已填日期进入叶详情，空日期进入补记编辑器。年初可包含上一记录年。
struct BackfillPickerSheet: View {
    @ObservedObject var model: AppModel
    var onOpenEntry: (UUID) -> Void
    var onWriteDay: (String) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule()
                .fill(WGTheme.inkLight.opacity(0.25))
                .frame(width: 44, height: 4)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 16)

            Text("Write a later leaf")
                .font(WGTheme.title(22))
                .foregroundStyle(WGTheme.inkLight)

            Text("Choose an open day from the last 7. Backfilled leaves count toward growth, but don't grow fruit.")
                .font(WGTheme.body(12))
                .foregroundStyle(WGTheme.secondaryInkLight)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 5)
                .padding(.bottom, 16)

            VStack(spacing: 0) {
                ForEach(model.backfillDays) { day in
                    row(for: day)
                }
            }
            .background(WGTheme.cardLight)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(WGTheme.inkLight.opacity(0.22), lineWidth: 1.2)
            )

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 22)
        .padding(.top, 12)
        .padding(.bottom, 22)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(WGTheme.paper(for: model.displayedPaperTheme).ignoresSafeArea())
    }

    @ViewBuilder
    private func row(for day: AppModel.BackfillDay) -> some View {
        Button {
            dismiss()
            if let entryID = day.entryID {
                onOpenEntry(entryID)
            } else {
                onWriteDay(day.key)
            }
        } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(dateText(day.date))
                        .font(WGTheme.body(14))
                        .foregroundStyle(WGTheme.inkLight)
                    if let yearText = yearText(day.date) {
                        Text(yearText)
                            .font(WGTheme.body(11))
                            .foregroundStyle(WGTheme.secondaryInkLight)
                    }
                }

                Spacer(minLength: 8)

                Text(statusText(day))
                    .font(WGTheme.body(12))
                    .foregroundStyle(day.isFilled ? WGTheme.secondaryInkLight : WGTheme.gold)

                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(WGTheme.secondaryInkLight)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(WGTheme.inkLight.opacity(0.12))
                .frame(height: 1)
                .padding(.leading, 14)
                .opacity(day.key == model.backfillDays.last?.key ? 0 : 1)
        }
    }

    private func statusText(_ day: AppModel.BackfillDay) -> String {
        if day.isBackfilled { return "Written later" }
        if day.isFilled { return "Written" }
        return "Open"
    }

    private func dateText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "EEEE, MMM d"
        return formatter.string(from: date)
    }

    private func yearText(_ date: Date) -> String? {
        let year = Calendar.current.component(.year, from: date)
        let currentYear = Calendar.current.component(.year, from: Date())
        return year == currentYear ? nil : String(year)
    }
}
