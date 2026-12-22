import SwiftUI

/// 「设置」里的「关于」：只留一行入口（右边显示版本号），点进去是详情页
struct HGAboutSection: View {
    var body: some View {
        Section {
            NavigationLink { HGAboutScreen() } label: {
                HGSettingRow(icon: "info.circle.fill", tint: HGTheme.settingGray, title: "关于红果Plus") {
                    Text("v\(HGUpdateChecker.currentVersion)").font(.subheadline.monospacedDigit()).foregroundStyle(HGTheme.textSecondary)
                }
            }
            .accessibilityIdentifier("hg.about.entry")
        } header: { Text("关于") }
        .listRowBackground(HGTheme.groupedRow)
    }
}

/// 关于详情：只留版本与协议声明（不带原仓库链接 / 图标 / 更新入口）
struct HGAboutScreen: View {
    var body: some View {
        List {
            Section {
                VStack(spacing: 8) {
                    Text("红果Plus").font(.title2.weight(.bold)).foregroundStyle(HGTheme.textPrimary)
                    Text("版本 \(HGUpdateChecker.currentVersion)（\(HGUpdateChecker.currentBuild)）")
                        .font(.footnote.monospacedDigit()).foregroundStyle(HGTheme.textSecondary)
                        .accessibilityIdentifier("hg.about.version")
                }
                .frame(maxWidth: .infinity).padding(.vertical, 8)
                .listRowBackground(Color.clear)
            }

            Section {
                Text("本 App 以 GPL-3.0 协议开源。本 App 只做第三方播放，内容版权归红果短剧及原作者所有。")
                    .font(.footnote).foregroundStyle(HGTheme.textSecondary)
            } header: { Text("协议") }
            .listRowBackground(HGTheme.groupedRow)
        }
        .scrollContentBackground(.hidden)
        .background(HGTheme.groupedBackground)
        .navigationTitle("关于")
        .navigationBarTitleDisplayMode(.inline)
    }
}
