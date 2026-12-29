// 电视壁纸 / 壁纸广场（TVKit）在红果Plus 里的接线：名字、存储位置、账号署名。
// 电视遥控 / 装电视 / 电视桌面 / Now 已移除，只保留壁纸链路需要的部分；
// 存储键和钥匙串服务名不能动，否则已保存的 Aerial 地址、广场标识会丢。
import SwiftUI

enum DTVApp {
    static let name = "果多"
    static let keychainService = "me.rrmm.hongguo.core"
    static let tokenService = "me.rrmm.hongguo.core"
    static func tokenAccount(_ id: String) -> String { "tv.token." + id }
    static func key(_ k: String) -> String { "hg." + k }

    /// HongGuoApp 启动时仍会调；遥控设备列表已移除，无事可迁，保留空实现
    static func migrate() {}

    /// 能不能在 App 里直接打开抖音作品
    static let playsDouyin = false

    static let accountFrom = "hongguo"
    static let accountName = "红果"
    @MainActor static func plazaAuthor() async -> DTVPlazaAuthor? {
        guard let i = try? await HGAPI.accountInfo(), i.signedIn, let n = i.name, !n.isEmpty else { return nil }
        return DTVPlazaAuthor(name: n, from: accountFrom, avatar: await DTVPlazaAuthor.face(i.avatar))
    }

    static func log(_ s: String) { HGTrace.log(s) }
    static func image(_ url: URL) async -> UIImage? { await HGImageCache.shared.image(url) }
    @MainActor static func keepAwake(_ key: String, _ on: Bool) { HGScreenAwake.set(key, on) }
}

enum DTVTheme {
    static let accent = HGTheme.accent
    static let textPrimary = HGTheme.textPrimary
    static let textSecondary = HGTheme.textSecondary
    static let textTertiary = HGTheme.textTertiary
    static let surface = HGTheme.surface
    static let surfaceHigh = HGTheme.surfaceHigh
    static let groupedBackground = HGTheme.groupedBackground
    static let toggleOn = HGTheme.toggleOn
    static let settingBlue = HGTheme.settingBlue
    static let settingGray = HGTheme.settingGray
    static let settingGreen = HGTheme.settingGreen
    static let radius = HGTheme.radius
    static let radiusSmall = HGTheme.radiusSmall
}

typealias HGSettingRow = DTVSettingRow

/// 果多不放抖音作品
struct DTVWorkHost: ViewModifier {
    @Binding var id: String?
    func body(content: Content) -> some View { content }
}
