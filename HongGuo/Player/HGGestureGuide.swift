import SwiftUI

/// 播放页手势说明卡片：只在设置页「手势说明」手动打开，不自动弹。
enum HGGestureGuide {
    struct Item: Identifiable, Equatable {
        let id: String
        let symbol: String
        let title: String
        let detail: String
    }

    static func items(up: HGTwoFingerChoice, down: HGTwoFingerChoice) -> [Item] {
        var list: [Item] = [
            Item(id: "swipe", symbol: "arrow.up.arrow.down", title: "上下滑", detail: "切换上一集 / 下一集"),
            Item(id: "seek", symbol: "arrow.left.arrow.right", title: "左右滑", detail: "快退 / 快进"),
            Item(id: "tap", symbol: "hand.tap", title: "单击 · 双击 · 长按", detail: UserDefaults.standard.bool(forKey: HGTapGuard.key) ? "出暂停键 · 点赞 · 按住 2 倍速" : "暂停继续 · 点赞 · 按住 2 倍速"),
        ]
        if up != .none { list.append(Item(id: "up", symbol: "arrow.up", title: "双指上滑", detail: up.title)) }
        if down != .none { list.append(Item(id: "down", symbol: "arrow.down", title: "双指下滑", detail: down.title)) }
        list += [
            Item(id: "side", symbol: "hand.draw", title: "双指左滑 / 右滑", detail: "剧集详情 / 返回"),
            Item(id: "pinch", symbol: "arrow.up.left.and.arrow.down.right", title: "双指捏合",
                 detail: "两指张开铺满全屏，捏拢恢复完整画面"),
        ]
        return list
    }

}

struct HGGestureGuideCard: View {
    let items: [HGGestureGuide.Item]
    let onDone: () -> Void

    private func row(_ item: HGGestureGuide.Item) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: item.symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(Circle().fill(.white.opacity(0.16)))
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                Text(item.detail).font(.footnote).foregroundStyle(.white.opacity(0.75))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("hg.gestureGuide.\(item.id)")
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture(perform: onDone)
                .accessibilityHidden(true)
            GeometryReader { geo in
                // 横屏（矮）：两列排，一屏放下不用滚
                let twoCol = geo.size.height < 560 && geo.size.width > 600
                ScrollView {
                    VStack(alignment: .leading, spacing: twoCol ? 12 : 14) {
                        Text("手势说明")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(.white)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 18, alignment: .leading), count: twoCol ? 2 : 1),
                                  alignment: .leading, spacing: twoCol ? 12 : 14) {
                            ForEach(items) { row($0) }
                        }
                        Button(action: onDone) {
                            Text("知道了")
                                .font(.headline)
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.white.opacity(0.92))
                        .foregroundStyle(.black)
                        .accessibilityIdentifier("hg.gestureGuide.done")
                    }
                    .padding(twoCol ? 18 : 22)
                    .frame(maxWidth: twoCol ? 640 : 360)
                    .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(.ultraThinMaterial))
                    .padding(.horizontal, 28)
                    .padding(.vertical, 16)
                    .frame(maxWidth: .infinity, minHeight: geo.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .environment(\.colorScheme, .dark)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("hg.gestureGuide")
        }
    }
}

