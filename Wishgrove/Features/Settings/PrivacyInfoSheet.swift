import SwiftUI

/// 设置 → Data & privacy：M1 无账号、无服务器、无追踪，只陈述当前真实数据流。
struct PrivacyInfoSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule()
                .fill(WGTheme.inkLight.opacity(0.25))
                .frame(width: 44, height: 4)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 16)

            Text("Data & privacy")
                .font(WGTheme.title(22))
                .foregroundStyle(WGTheme.inkLight)
                .padding(.bottom, 16)

            VStack(alignment: .leading, spacing: 14) {
                privacyBlock(
                    title: "On this device only",
                    body: "Wishes, moods, fruit and tree progress are stored locally. Wishgrove has no account and no server collecting your entries."
                )
                privacyBlock(
                    title: "Reminders stay local",
                    body: "Daily reminders are scheduled by iOS on your device. No push token or message content is sent to a server."
                )
                privacyBlock(
                    title: "Purchases",
                    body: "Pro purchases are handled by the App Store. Wishgrove receives your purchase status, not your payment details."
                )
                privacyBlock(
                    title: "Export and removal",
                    body: "You can export a JSON copy from Settings. Uninstalling Wishgrove removes the data stored on this device; import/restore is coming in a later update."
                )
            }

            Spacer(minLength: 18)

            Button {
                dismiss()
            } label: {
                Text("Done")
            }
            .buttonStyle(WGPrimaryButtonStyle())
        }
        .padding(.horizontal, 22)
        .padding(.top, 12)
        .padding(.bottom, 22)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(WGTheme.cardLight.ignoresSafeArea())
    }

    private func privacyBlock(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(WGTheme.inkLight)
            Text(body)
                .font(WGTheme.body(13))
                .foregroundStyle(WGTheme.secondaryInkLight)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
