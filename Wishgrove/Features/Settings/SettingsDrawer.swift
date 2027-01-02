import SwiftUI

/// F1 设置抽屉：主页左上进入，不占底部栏。
/// M1 只让「纸色」「Pro」真正可用，其余行明确标 Soon，不做点了没反应的假入口。
struct SettingsDrawer: View {
    @ObservedObject var model: AppModel
    @ObservedObject var pro = ProStore.shared

    @State private var showReminders = false
    @State private var showPrivacy = false

    var onClose: () -> Void
    var onOpenPaper: () -> Void
    var onOpenSpecies: () -> Void
    var onOpenPro: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    group(title: "Your tree") {
                        linkRow(
                            title: "Paper",
                            value: model.paperTheme.displayName,
                            action: onOpenPaper
                        )
                        linkRow(
                            title: "Wishgrove Pro",
                            value: pro.isEntitled ? "Active" : "Free",
                            action: onOpenPro
                        )
                        linkRow(
                            title: "Species",
                            value: model.species.displayName,
                            action: onOpenSpecies
                        )
                    }

                    group(title: "Reminders") {
                        linkRow(
                            title: "Daily reminder",
                            value: reminderValue,
                            action: { showReminders = true }
                        )
                    }

                    group(title: "Data") {
                        soonRow("Backup & restore", value: nil)
                        linkRow(
                            title: "Data & privacy",
                            value: "On device",
                            action: { showPrivacy = true }
                        )
                        soonRow("Remove my tree", value: nil)
                        soonRow("About Wishgrove", value: Self.shortVersion)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 24)
            }

            Text("Leaves, fruit and history stay on this device.")
                .font(WGTheme.body(11))
                .foregroundStyle(WGTheme.secondaryInkLight)
                .padding(.horizontal, 20)
                .padding(.bottom, 18)
        }
        .frame(width: 288)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(WGTheme.cardLight)
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(WGTheme.inkLight)
                .frame(width: 2)
        }
        .sheet(isPresented: $showReminders) {
            ReminderSettingsSheet(model: model)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.hidden)
        }
        .sheet(isPresented: $showPrivacy) {
            PrivacyInfoSheet()
                .presentationDetents([.medium])
                .presentationDragIndicator(.hidden)
        }
    }

    private var reminderValue: String {
        guard model.reminderEnabled else { return "Off" }
        return model.reminderTimeText ?? "On"
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Wishgrove")
                    .font(WGTheme.title(20))
                    .foregroundStyle(WGTheme.inkLight)

                Text("\(model.recordedDays) days this year")
                    .font(WGTheme.body(11))
                    .foregroundStyle(WGTheme.secondaryInkLight)
            }

            Spacer(minLength: 8)

            Button {
                onClose()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(WGTheme.inkLight)
                    .frame(width: 28, height: 28)
                    .background(WGTheme.cardLight)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(WGTheme.inkLight, lineWidth: 1.8))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close settings")
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 14)
    }

    // MARK: - Building blocks

    private func group<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .bold))
                .tracking(0.9)
                .foregroundStyle(WGTheme.secondaryInkLight)
                .padding(.bottom, 7)

            VStack(spacing: 0) {
                content()
            }
            .background(WGTheme.cardLight)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(WGTheme.inkLight.opacity(0.22), lineWidth: 1.2)
            )
        }
    }

    private func linkRow(title: String, value: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            rowBody(title: title, value: value, isEnabled: true)
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) { hairline }
    }

    private func soonRow(_ title: String, value: String?) -> some View {
        rowBody(title: title, value: value, isEnabled: false)
            .overlay(alignment: .bottom) { hairline }
    }

    private func rowBody(title: String, value: String?, isEnabled: Bool) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(WGTheme.body(14))
                .foregroundStyle(isEnabled ? WGTheme.inkLight : WGTheme.inkLight.opacity(0.55))

            Spacer(minLength: 6)

            if let value {
                Text(value)
                    .font(WGTheme.body(12))
                    .foregroundStyle(WGTheme.secondaryInkLight)
                    .lineLimit(1)
            }

            if isEnabled {
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(WGTheme.secondaryInkLight)
            } else {
                Text("Soon")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(0.5)
                    .foregroundStyle(WGTheme.secondaryInkLight)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .overlay(
                        Capsule().stroke(WGTheme.inkLight.opacity(0.28), lineWidth: 1)
                    )
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }

    private var hairline: some View {
        Rectangle()
            .fill(WGTheme.inkLight.opacity(0.12))
            .frame(height: 1)
            .padding(.leading, 13)
    }

    private static var shortVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—"
        return "\(version) (\(build))"
    }
}
