import Foundation

/// 版本信息（更新提示已去除：不查任何更新源、不弹任何更新弹窗）。
enum HGUpdateChecker {

    static var currentVersion: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "0"
    }
    static var currentBuild: String {
        (Bundle.main.infoDictionary?["CFBundleVersion"] as? String) ?? "0"
    }
}
