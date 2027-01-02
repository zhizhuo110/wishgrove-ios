import SwiftUI
import UIKit

/// 设置 → Reminders：管理每日提醒开关、预设时间与自定义时间。
/// W2 首启只给一次授权流程；这里是之后唯一的管理入口。
struct ReminderSettingsSheet: View {
    @ObservedObject var model: AppModel
    @Environment(\.dismiss) private var dismiss

    @State private var systemDenied = false
    @State private var customDate: Date = Date()

    private let presets: [ReminderChoice] = [.morning, .endOfDay, .beforeSleep]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule()
                .fill(WGTheme.inkLight.opacity(0.25))
                .frame(width: 44, height: 4)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 16)

            Text("Daily reminder")
                .font(WGTheme.title(22))
                .foregroundStyle(WGTheme.inkLight)

            Text("One quiet nudge to hang today's leaf. No streaks, no pressure.")
                .font(WGTheme.body(12))
                .foregroundStyle(WGTheme.secondaryInkLight)
                .padding(.top, 5)
                .padding(.bottom, 18)

            VStack(spacing: 0) {
                HStack {
                    Text("Remind me")
                        .font(WGTheme.body(15))
                        .foregroundStyle(WGTheme.inkLight)
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { model.reminderEnabled },
                        set: { newValue in
                            Task { await toggle(newValue) }
                        }
                    ))
                    .labelsHidden()
                    .tint(WGTheme.leaf)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 13)
            }
            .background(WGTheme.cardLight)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(WGTheme.inkLight.opacity(0.22), lineWidth: 1.2)
            )

            if model.reminderEnabled {
                Text("TIME")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.9)
                    .foregroundStyle(WGTheme.secondaryInkLight)
                    .padding(.top, 20)
                    .padding(.bottom, 7)

                VStack(spacing: 0) {
                    ForEach(presets) { choice in
                        presetRow(choice)
                    }

                    HStack {
                        Text("Custom time")
                            .font(WGTheme.body(14))
                            .foregroundStyle(WGTheme.inkLight)
                        Spacer()
                        DatePicker(
                            "",
                            selection: $customDate,
                            displayedComponents: .hourAndMinute
                        )
                        .labelsHidden()
                        .onChange(of: customDate) { date in
                            let components = Calendar.current.dateComponents([.hour, .minute], from: date)
                            model.updateReminderTime(
                                hour: components.hour ?? 21,
                                minute: components.minute ?? 30
                            )
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .overlay(alignment: .bottom) { hairline }
                }
                .background(WGTheme.cardLight)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(WGTheme.inkLight.opacity(0.22), lineWidth: 1.2)
                )
            }

            if systemDenied {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Notifications are turned off in iOS Settings.")
                        .font(WGTheme.body(12))
                        .foregroundStyle(WGTheme.secondaryInkLight)
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Text("Open iOS Settings")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(WGTheme.inkLight)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 14)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 22)
        .padding(.top, 12)
        .padding(.bottom, 22)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(WGTheme.paper(for: model.displayedPaperTheme).ignoresSafeArea())
        .task {
            await model.refreshNotificationAuthorization()
            systemDenied = !model.reminderEnabled
            syncCustomDateFromModel()
        }
    }

    private func presetRow(_ choice: ReminderChoice) -> some View {
        let selected = model.reminderPreset == choice
        return Button {
            model.selectReminderPreset(choice)
        } label: {
            HStack {
                Text(choice.title)
                    .font(WGTheme.body(14))
                    .foregroundStyle(WGTheme.inkLight)
                Spacer()
                if let timeText = choice.timeText {
                    Text(timeText)
                        .font(WGTheme.body(12))
                        .foregroundStyle(WGTheme.secondaryInkLight)
                }
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(WGTheme.inkLight)
                        .frame(width: 16)
                } else {
                    Color.clear.frame(width: 16)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) { hairline }
    }

    private var hairline: some View {
        Rectangle()
            .fill(WGTheme.inkLight.opacity(0.12))
            .frame(height: 1)
            .padding(.leading, 14)
    }

    private func toggle(_ enabled: Bool) async {
        let granted = await model.setReminderEnabled(enabled)
        systemDenied = enabled && !granted
        if granted { syncCustomDateFromModel() }
    }

    private func syncCustomDateFromModel() {
        guard let time = model.reminderTime else { return }
        var components = DateComponents()
        components.hour = time.hour
        components.minute = time.minute
        if let date = Calendar.current.date(from: components) {
            customDate = date
        }
    }
}
