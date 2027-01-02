import SwiftUI
import LocalAuthentication
#if canImport(UIKit)
import UIKit
#endif

/// F31：冷启动锁定、后台超过宽限期重新锁定，以及系统生物识别/设备密码验证。
/// 认证只发生在本机；失败不提供绕过入口。
@MainActor
final class AppLockManager: ObservableObject {
    @Published var isLocked: Bool
    /// 进入非活跃状态时立即用纸色遮蔽，避免系统快照暴露内容。
    @Published var isMasked = false
    @Published var lastErrorMessage: String?

    private var backgroundedAt: Date?
    private let graceInterval: TimeInterval = 30

    #if canImport(UIKit)
    private var windowMask: UIView?
    #endif

    init(enabled: Bool) {
        _isLocked = Published(initialValue: enabled)
    }

    var shouldCover: Bool {
        isLocked || isMasked
    }

    /// 用户在设置中完成认证后同步开关；开启不立即锁定当前会话。
    func configurationChanged(_ enabled: Bool) {
        if enabled {
            lastErrorMessage = nil
        } else {
            isLocked = false
            isMasked = false
            backgroundedAt = nil
            lastErrorMessage = nil
            removeWindowMask()
        }
    }

    func handleScenePhase(_ phase: ScenePhase, enabled: Bool) {
        guard enabled else {
            isLocked = false
            isMasked = false
            backgroundedAt = nil
            return
        }

        switch phase {
        case .active:
            isMasked = false
            removeWindowMask()
            // 30 秒内从后台返回不要求重新认证；超过则保持锁定。
            if let backgroundedAt,
               Date().timeIntervalSince(backgroundedAt) <= graceInterval {
                isLocked = false
            }
            backgroundedAt = nil

        case .inactive:
            // 控制中心/任务切换/系统权限弹窗等也先遮蔽快照。
            isMasked = true
            showWindowMask()

        case .background:
            backgroundedAt = Date()
            isMasked = true
            isLocked = true
            showWindowMask()
        }
    }

    @discardableResult
    func authenticate(reason: String) async -> Bool {
        let context = LAContext()
        context.localizedCancelTitle = "Cancel"

        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            lastErrorMessage = Self.message(for: error)
            return false
        }

        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthentication,
                localizedReason: reason
            )
            if success {
                isLocked = false
                isMasked = false
                lastErrorMessage = nil
                removeWindowMask()
            }
            return success
        } catch {
            // 用户取消/失败时留在锁屏，不显示吓人的错误；真正不可用才给说明。
            if let laError = error as? LAError, laError.code == .userCancel {
                lastErrorMessage = nil
            } else {
                lastErrorMessage = error.localizedDescription
            }
            return false
        }
    }

    // MARK: - Snapshot mask

    #if canImport(UIKit)
    private func showWindowMask() {
        guard windowMask == nil else { return }
        let scenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
        guard let window = scenes.flatMap(\.windows).first(where: \.isKeyWindow)
                ?? scenes.flatMap(\.windows).first else { return }

        let mask = UIView(frame: window.bounds)
        mask.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        mask.backgroundColor = UIColor(WGTheme.paperLight)
        window.addSubview(mask)
        windowMask = mask
    }

    private func removeWindowMask() {
        windowMask?.removeFromSuperview()
        windowMask = nil
    }
    #else
    private func showWindowMask() {}
    private func removeWindowMask() {}
    #endif

    private static func message(for error: NSError?) -> String {
        guard let error else {
            return "Set up Face ID or a device passcode to use App Lock."
        }
        if error.domain == LAError.errorDomain {
            switch LAError.Code(rawValue: error.code) {
            case .passcodeNotSet, .biometryNotAvailable:
                return "Set up a device passcode (and Face ID if available) to use App Lock."
            case .biometryNotEnrolled:
                return "Face ID isn't set up. You can use your device passcode after setting one."
            default:
                return error.localizedDescription
            }
        }
        return error.localizedDescription
    }
}
