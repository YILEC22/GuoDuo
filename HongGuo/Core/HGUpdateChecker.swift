import Foundation

/// 版本信息（更新提示已去除：不查原仓库更新源、不弹任何更新弹窗）。
/// distBase 仅供「安装到电视」拉电视版安装包清单。
enum HGUpdateChecker {
    static let distBase = "https://dl.oneduo.app/guoduo"

    static var currentVersion: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "0"
    }
    static var currentBuild: String {
        (Bundle.main.infoDictionary?["CFBundleVersion"] as? String) ?? "0"
    }
}
