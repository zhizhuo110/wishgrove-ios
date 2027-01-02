import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// 骨架 + 叶层：骨架按阶段换图，叶子只来自用户记录，按 365 叶位坐标落点。
struct TreeLayerView: View {
    let assetName: String
    let slots: [CGPoint]
    let leaves: [AppModel.HangingLeaf]
    let recommendedSlot: Int?
    var onTapLeaf: ((UUID) -> Void)?

    var body: some View {
        GeometryReader { geo in
            let fitted = Self.fittedRect(imageName: assetName, in: geo.size)

            ZStack(alignment: .topLeading) {
                Image(assetName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: geo.size.width, height: geo.size.height)

                ForEach(leaves) { leaf in
                    leafMark(leaf: leaf, fitted: fitted)
                }

                if let recommendedSlot, leaves.isEmpty || recommendedSlot > 0 {
                    recommendedMark(slot: recommendedSlot, fitted: fitted)
                }
            }
        }
        .accessibilityLabel("Your tree with \(leaves.count) leaves")
    }

    private func point(_ slot: Int, in fitted: CGRect) -> CGPoint? {
        guard slots.indices.contains(slot - 1) else { return nil }
        let p = slots[slot - 1]
        return CGPoint(x: fitted.minX + p.x * fitted.width,
                       y: fitted.minY + p.y * fitted.height)
    }

    private func leafSize(in fitted: CGRect) -> CGFloat {
        max(7, fitted.width * 0.036)
    }

    @ViewBuilder
    private func leafMark(leaf: AppModel.HangingLeaf, fitted: CGRect) -> some View {
        if let center = point(leaf.slot, in: fitted) {
            let size = leafSize(in: fitted) * (leaf.isToday ? 1.35 : 1)
            // 美术叶片只有约 8–14pt，点击热区扩到至少 28pt，避免点不中。
            let hitSize = max(28, size + 14)

            Button {
                onTapLeaf?(leaf.id)
            } label: {
                Image("oak-leaf")
                    .resizable()
                    .scaledToFit()
                    .frame(width: size, height: size)
                    .rotationEffect(.degrees(Self.rotation(for: leaf.slot)))
                    .saturation(leaf.isBackfilled ? 0.88 : 1)
                    .opacity(leaf.isToday ? 1 : 0.94)
                    .frame(width: hitSize, height: hitSize)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .position(center)
            .accessibilityLabel(leafAccessibilityLabel(leaf))
            .accessibilityHint("Opens this leaf")
        }
    }

    private func leafAccessibilityLabel(_ leaf: AppModel.HangingLeaf) -> String {
        if leaf.isToday { return "Today's leaf" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "MMMM d"
        if let date = WishDayCalendar.noonDate(from: leaf.logicalDate, calendar: .current) {
            return formatter.string(from: date) + (leaf.isBackfilled ? ", written later" : "")
        }
        return leaf.isBackfilled ? "Leaf written later" : "Leaf"
    }

    @ViewBuilder
    private func recommendedMark(slot: Int, fitted: CGRect) -> some View {
        if let center = point(slot, in: fitted) {
            Circle()
                .strokeBorder(WGTheme.inkLight.opacity(0.22), style: StrokeStyle(lineWidth: 1, dash: [2, 3]))
                .frame(width: leafSize(in: fitted) * 1.2, height: leafSize(in: fitted) * 1.2)
                .position(center)
        }
    }

    /// 固定旋转角，让每片叶朝向略有差别但重进 App 不变。
    static func rotation(for slot: Int) -> Double {
        let seed = Double((slot &* 2654435761) % 360)
        return seed - 180
    }

    /// 图片按 aspectFit 后的真实绘制区域，叶位坐标要贴在这个矩形上。
    static func fittedRect(imageName: String, in size: CGSize) -> CGRect {
        guard size.width > 0, size.height > 0 else { return .zero }
        #if canImport(UIKit)
        let imageSize = UIImage(named: imageName)?.size ?? CGSize(width: 1, height: 1)
        #else
        let imageSize = CGSize(width: 1, height: 1)
        #endif
        let scale = min(size.width / imageSize.width, size.height / imageSize.height)
        let w = imageSize.width * scale
        let h = imageSize.height * scale
        return CGRect(x: (size.width - w) / 2, y: (size.height - h) / 2, width: w, height: h)
    }
}

extension TreeStage {
    /// 裸骨架素材：M1 只出 Oak 四档，其他树种暂时沿用自带阶段图。
    func bareAssetName(for species: Species) -> String {
        guard species == .oak else { return "\(species.rawValue)-\(rawValue)" }
        switch self {
        case .t1: return "oak-bare-1"
        case .t1b: return "oak-bare-2"
        case .t2: return "oak-bare-3"
        case .t3, .t4: return "oak-bare-4"
        }
    }
}
