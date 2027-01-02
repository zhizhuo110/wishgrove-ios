import SwiftUI

/// 设置 → Privacy & Lock：应用锁免费（F31/§7.4），开关前后都要求系统认证。
struct AppLockSettingsSheet: View {
    @ObservedObject var model: AppModel
    @ObservedObject var lockManager: AppLockManager
    @Environment(\.dismiss) private var dismiss

    @State private var isAuthenticating = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule()
                .fill(WGTheme.inkLight.opacity(0.25))
                .frame(width: 44, height: 4)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 16)

            Text("Privacy & Lock")
                .font(WGTheme.title(22))
                .foregroundStyle(WGTheme.inkLight)

            Text("Lock Wishgrove with Face ID or your device passcode. It asks again after cold start or more than 30 seconds in the background.")
                .font(WGTheme.body(12))
                .foregroundStyle(WGTheme.secondaryInkLight)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 5)
                .padding(.bottom, 18)

            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("App Lock")
                            .font(WGTheme.body(15))
                            .foregroundStyle(WGTheme.inkLight)
                        Text(model.appLockEnabled ? "On" : "Off")
                            .font(WGTheme.body(12))
                            .foregroundStyle(WGTheme.secondaryInkLight)
                    }
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { model.appLockEnabled },
                        set: { newValue in Task { await setEnabled(newValue) } }
                    ))
                    .labelsHidden()
                    .tint(WGTheme.leaf)
                    .disabled(isAuthenticating)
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

            if let message = lockManager.lastErrorMessage {
                Text(message)
                    .font(WGTheme.body(12))
                    .foregroundStyle(WGTheme.danger)
                    .padding(.top, 12)
            }

            Text("App Lock is free and stays on this device. Wishgrove has no account and no server copy of your entries.")
                .font(WGTheme.body(11))
                .foregroundStyle(WGTheme.secondaryInkLight)
                .padding(.top, 14)

            Spacer(minLength: 0)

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
        .background(WGTheme.paper(for: model.displayedPaperTheme).ignoresSafeArea())
    }

    private func setEnabled(_ enabled: Bool) async {
        guard !isAuthenticating else { return }
        isAuthenticating = true
        defer { isAuthenticating = false }

        let reason = enabled
            ? "Authenticate to turn on App Lock."
            : "Authenticate to turn off App Lock."
        let succeeded = await lockManager.authenticate(reason: reason)

        guard succeeded else { return }
        model.setAppLockEnabled(enabled)
        lockManager.configurationChanged(enabled)
    }
}
