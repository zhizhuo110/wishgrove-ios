import SwiftUI

/// §3.1 五个心情主档与色值；子档在 M1 写叶页不展开。
enum WishMood {
    static let options: [(name: String, color: Color)] = [
        ("Rough", Color(red: 0x5C / 255, green: 0x6E / 255, blue: 0x43 / 255)),
        ("Low", Color(red: 0x8F / 255, green: 0xA0 / 255, blue: 0x6B / 255)),
        ("Okay", Color(red: 0x7A / 255, green: 0x9A / 255, blue: 0x5E / 255)),
        ("Good", Color(red: 0x9D / 255, green: 0xBB / 255, blue: 0x4E / 255)),
        ("Great", Color(red: 0xCB / 255, green: 0x7C / 255, blue: 0x46 / 255))
    ]

    static func color(_ name: String) -> Color {
        options.first(where: { $0.name == name })?.color ?? WGTheme.secondaryInkLight
    }
}

/// 写叶页的一行心情：默认收起为「How's today? <当前> Change」，
/// 展开后是 5 个主档色点（U05：不重复铺 5 个大按钮）。
struct MoodPickerRow: View {
    @Binding var mood: String
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(.easeOut(duration: 0.15)) { expanded.toggle() }
            } label: {
                HStack(spacing: 8) {
                    Circle()
                        .fill(WishMood.color(mood))
                        .frame(width: 12, height: 12)

                    Text("How's today?")
                        .font(WGTheme.body(13))
                        .foregroundStyle(WGTheme.secondaryInkLight)

                    Text(mood)
                        .font(WGTheme.body(13))
                        .foregroundStyle(WGTheme.inkLight)

                    Text("Change")
                        .font(WGTheme.body(13))
                        .foregroundStyle(WGTheme.secondaryInkLight)
                        .underline()

                    Spacer()
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Mood: \(mood). Change")

            if expanded {
                HStack(spacing: 14) {
                    ForEach(WishMood.options, id: \.name) { option in
                        Button {
                            mood = option.name
                        } label: {
                            VStack(spacing: 5) {
                                Circle()
                                    .fill(option.color)
                                    .frame(width: 30, height: 30)
                                    .overlay(
                                        Circle().stroke(WGTheme.inkLight,
                                                        lineWidth: mood == option.name ? 2.2 : 0)
                                    )
                                Text(option.name)
                                    .font(WGTheme.body(10))
                                    .foregroundStyle(WGTheme.secondaryInkLight)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(mood == option.name ? [.isSelected] : [])
                    }
                }
                .padding(.vertical, 8)
            }
        }
    }
}
