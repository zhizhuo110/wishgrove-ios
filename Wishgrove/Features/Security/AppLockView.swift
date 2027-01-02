import SwiftUI

/// F31 锁屏：纯纸、无树、无数字、无愿望摘要；只保留品牌与解锁动作。
struct AppLockView: View {
    @ObservedObject var lockManager: AppLockManager

    var body: some View {
        VStack(spacing: 18) {
            Spacer()

            Text("Wishgrove")
                .font(WGTheme.title(28))
                .foregroundStyle(WGTheme.inkLight)

            Text("Your tree is private.")
                .font(WGTheme.body(13))
                .foregroundStyle(WGTheme.secondaryInkLight)

            Spacer()

            Button {
                Task {
                    await lockManager.authenticate(reason: "Unlock Wishgrove.")
                }
            } label: {
                Label("Unlock with Face ID or passcode", systemImage: "faceid")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(WGTheme.inkLight)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(WGTheme.cardLight)
                    .clipShape(Capsule())
                    .overlay(
                        Capsule().stroke(WGTheme.inkLight, lineWidth: 2)
                    )
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 34)
            .padding(.bottom, 42)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(WGTheme.paperLight.ignoresSafeArea())
        .task {
            // 回到前台且超过宽限期时直接发起一次系统验证；取消后可点按钮重试。
            await lockManager.authenticate(reason: "Unlock Wishgrove.")
        }
    }
}

/// 非活跃/快照遮蔽：不需要解锁按钮，只盖住内容。
struct AppMaskView: View {
    var body: some View {
        WGTheme.paperLight.ignoresSafeArea()
    }
}
