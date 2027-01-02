import SwiftUI

/// U07/R17：365 点阵展开态。三维状态组合：
/// 时间（past/today/future）× 记录（empty/filled/backfilled）× 可否补记。
/// 已填格打开叶详情；D−7…D−1 空格进入补记；未来与超窗空格无写入动作。
struct YearStripSheet: View {
    @ObservedObject var model: AppModel
    var onOpenEntry: (UUID) -> Void
    var onBackfill: (String) -> Void
    var onPickEarlier: () -> Void

    @Environment(\.dismiss) private var dismiss

    private let columns = Array(repeating: GridItem(.fixed(15), spacing: 7), count: 15)

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Capsule()
                .fill(WGTheme.inkLight.opacity(0.25))
                .frame(width: 44, height: 4)
                .frame(maxWidth: .infinity)

            Text("\(model.yearDayKeys.count) days this year · \(model.recordedDays) filled")
                .font(WGTheme.title(18))
                .foregroundStyle(WGTheme.inkLight)

            ScrollView(.vertical, showsIndicators: true) {
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(model.yearDayKeys, id: \.self) { key in
                        cell(for: key)
                    }
                }
                .padding(.vertical, 6)
            }
            .frame(maxHeight: 240)

            legend

            Button {
                dismiss()
                onPickEarlier()
            } label: {
                Text("Choose another recent day")
            }
            .buttonStyle(WGSecondaryButtonStyle())
            .padding(.top, 14)
        }
        .padding(.horizontal, 22)
        .padding(.top, 12)
        .padding(.bottom, 22)
        .background(WGTheme.cardLight.ignoresSafeArea())
    }

    @ViewBuilder
    private func cell(for key: String) -> some View {
        let entry = model.entry(on: key)
        let isToday = key == model.todayKey
        let isFuture = model.isFutureDay(key: key)
        let canBackfill = model.canBackfill(key: key)

        if let entry {
            Button {
                dismiss()
                onOpenEntry(entry.id)
            } label: {
                Circle()
                    .fill(entry.isBackfilled
                          ? WGTheme.leaf.opacity(0.42)
                          : WGTheme.leaf)
                    .frame(width: 11, height: 11)
                    .overlay(
                        Circle().stroke(WGTheme.inkLight.opacity(isToday ? 0.9 : 0), lineWidth: 1.6)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(key), filled")
        } else if isToday || canBackfill {
            Button {
                dismiss()
                onBackfill(key)
            } label: {
                Circle()
                    .strokeBorder(
                        isToday ? WGTheme.inkLight : WGTheme.gold,
                        style: StrokeStyle(lineWidth: 1.4, dash: [2.5, 2.5])
                    )
                    .frame(width: 11, height: 11)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isToday ? "\(key), write today" : "\(key), backfill")
        } else {
            Circle()
                .fill(WGTheme.inkLight.opacity(isFuture ? 0.06 : 0.12))
                .frame(width: 11, height: 11)
                .accessibilityHidden(true)
        }
    }

    private var legend: some View {
        HStack(spacing: 16) {
            legendDot(color: WGTheme.leaf, label: "Filled")
            legendDot(color: WGTheme.leaf.opacity(0.42), label: "Written later")
            HStack(spacing: 5) {
                Circle()
                    .strokeBorder(WGTheme.gold, style: StrokeStyle(lineWidth: 1.3, dash: [2, 2]))
                    .frame(width: 10, height: 10)
                Text("Open to fill")
                    .font(WGTheme.body(10))
                    .foregroundStyle(WGTheme.secondaryInkLight)
            }
            Spacer()
        }
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 10, height: 10)
            Text(label)
                .font(WGTheme.body(10))
                .foregroundStyle(WGTheme.secondaryInkLight)
        }
    }
}
