import Foundation
import LocalAuthentication
import UIKit

/// Hano Face ID 锁：设置里开启后，进Hano专栏 / Hano记录前要验证本人。
/// 验证通过后本次前台会话内记住，切到后台回来重新锁（didEnterBackground 清除）。
@MainActor @Observable
final class HGHuangguoLock {
    static let shared = HGHuangguoLock()
    static let enabledKey = "hg.huangguo.faceIDLock"

    /// 本次前台会话是否已验证通过（不落盘）
    private(set) var unlocked = false
    @ObservationIgnored private var authenticating = false

    var enabled: Bool { UserDefaults.standard.bool(forKey: Self.enabledKey) }
    var isLocked: Bool { enabled && !unlocked }

    private init() {
        NotificationCenter.default.addObserver(forName: UIApplication.didEnterBackgroundNotification,
                                               object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.unlocked = false }
        }
    }

    /// 进Hano内容前调用：没开锁 / 本次已验证直接放行；否则弹 Face ID（失败可退设备密码）。
    /// 返回 false = 取消或验证失败，调用方停留在当前页。
    func unlockIfNeeded() async -> Bool {
        guard isLocked else { return true }
        guard await authenticate(reason: "解锁Hano专栏") else { return false }
        unlocked = true
        return true
    }

    /// 开 / 关锁都要先验证本人，验证通过才改状态。返回是否改成功。
    @discardableResult
    func setEnabled(_ on: Bool) async -> Bool {
        guard on != enabled else { return true }
        guard await authenticate(reason: on ? "开启Hano Face ID 锁" : "关闭Hano Face ID 锁") else { return false }
        UserDefaults.standard.set(on, forKey: Self.enabledKey)
        unlocked = on   // 刚验证过本人：开启后本次会话不用再弹；关闭后无所谓
        return true
    }

    /// 先 Face ID / Touch ID；不可用或验证失败（用户主动取消除外）再退设备密码。
    private func authenticate(reason: String) async -> Bool {
        guard !authenticating else { return false }
        authenticating = true
        defer { authenticating = false }
        let context = LAContext()
        context.localizedFallbackTitle = "输入密码"
        var error: NSError?
        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            switch await evaluate(context, .deviceOwnerAuthenticationWithBiometrics, reason) {
            case .success:
                return true
            case .cancelled:
                return false
            case .failed:
                break   // 退到设备密码
            }
        }
        // 生物识别不可用 / 没通过：设备密码兜底（新 context，避免复用已失败的）
        let fallback = LAContext()
        error = nil
        guard fallback.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else { return false }
        return await evaluate(fallback, .deviceOwnerAuthentication, reason) == .success
    }

    private enum AuthResult { case success, cancelled, failed }

    private func evaluate(_ context: LAContext, _ policy: LAPolicy, _ reason: String) async -> AuthResult {
        await withCheckedContinuation { (continuation: CheckedContinuation<AuthResult, Never>) in
            context.evaluatePolicy(policy, localizedReason: reason) { ok, error in
                if ok {
                    continuation.resume(returning: .success)
                } else if let code = (error as? LAError)?.code,
                          code == .userCancel || code == .systemCancel || code == .appCancel {
                    continuation.resume(returning: .cancelled)
                } else {
                    continuation.resume(returning: .failed)
                }
            }
        }
    }
}
