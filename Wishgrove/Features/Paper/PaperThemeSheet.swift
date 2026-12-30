import SwiftUI

/// E3 纸色。Sage 免费可留；Warm Linen / Morning Air 属 Pro，未解锁时只能预览。
struct PaperThemeSheet: View {
    @ObservedObject var model: AppModel
    @ObservedObject var pro = ProStore.shared
    @Environment(\.dismiss) private var dismiss

    @State private var showsPaywall = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    header
                    rows
                    messages
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            Button {
                dismiss()
            } label: {
                Text("Done")
            }
            .buttonStyle(WGSecondaryButtonStyle())
            .padding(.top, 12)
        }
        .padding(.horizontal, 22)
        .padding(.top, 12)
        .padding(.bottom, 22)
        .background(WGTheme.cardLight.ignoresSafeArea())
        .sheet(isPresented: $showsPaywall) {
            PaywallSheet()
                .presentationDetents([.large])
                .presentationDragIndicator(.hidden)
        }
        .onChange(of: pro.isEntitled) { entitled in
            // 购买成功后，把正在预览的纸色直接留下，不用再点一次。
            guard entitled, let preview = model.previewPaperTheme else { return }
            model.keepPaperTheme(preview)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule()
                .fill(WGTheme.inkLight.opacity(0.25))
                .frame(width: 44, height: 4)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 14)

            Text("Paper")
                .font(WGTheme.title(24))
                .foregroundStyle(WGTheme.inkLight)

            Text("The paper behind your tree. It never changes what you have written.")
                .font(WGTheme.body(12))
                .foregroundStyle(WGTheme.secondaryInkLight)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
                .padding(.bottom, 16)
        }
    }

    private var rows: some View {
        VStack(spacing: 10) {
            ForEach(PaperTheme.allCases, id: \.self) { theme in
                row(for: theme)
            }
        }
    }

    @ViewBuilder
    private var messages: some View {
        if let message = model.paperErrorMessage {
            Text(message)
                .font(WGTheme.body(12))
                .foregroundStyle(WGTheme.secondaryInkLight)
                .padding(.top, 10)
        }

        if showsProFooter {
            previewCard
                .padding(.top, 14)

            proFooter
                .padding(.top, 10)
        }
    }

    /// 纸色预览：同一棵树铺在候选纸上，所见即上屏后的样子。
    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(WGTheme.paper(for: model.displayedPaperTheme))

                Image("\(model.species.rawValue)-\(model.stage.rawValue)")
                    .resizable()
                    .scaledToFit()
                    .padding(.horizontal, 26)
                    .padding(.vertical, 10)
            }
            .frame(height: 150)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(WGTheme.inkLight.opacity(0.85), lineWidth: 1.4)
            )

            Text("Preview · \(model.displayedPaperTheme.displayName)")
                .font(WGTheme.body(11))
                .foregroundStyle(WGTheme.secondaryInkLight)
        }
    }

    // MARK: - Rows

    private func row(for theme: PaperTheme) -> some View {
        let isSelected = model.displayedPaperTheme == theme
        let isKept = model.paperTheme == theme

        return Button {
            select(theme)
        } label: {
            HStack(spacing: 12) {
                swatch(for: theme)

                VStack(alignment: .leading, spacing: 3) {
                    Text(theme.displayName)
                        .font(WGTheme.body(15))
                        .foregroundStyle(WGTheme.inkLight)

                    Text(theme.summary)
                        .font(WGTheme.body(12))
                        .foregroundStyle(WGTheme.secondaryInkLight)
                }

                Spacer(minLength: 6)

                trailingMark(for: theme, isSelected: isSelected, isKept: isKept)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .background(WGTheme.cardLight)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(WGTheme.inkLight, lineWidth: isSelected ? 2.5 : 1.6)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel(for: theme, isKept: isKept))
        .accessibilityAddTraits(isKept ? [.isSelected] : [])
    }

    private func swatch(for theme: PaperTheme) -> some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(WGTheme.paper(for: theme))
            .frame(width: 54, height: 54)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(WGTheme.inkLight.opacity(0.85), lineWidth: 1.4)
            )
    }

    @ViewBuilder
    private func trailingMark(for theme: PaperTheme, isSelected: Bool, isKept: Bool) -> some View {
        if isKept {
            Image(systemName: "checkmark")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(WGTheme.inkLight)
                .frame(width: 22, height: 22)
                .background(WGTheme.secondaryPaperLight)
                .clipShape(Circle())
                .overlay(Circle().stroke(WGTheme.inkLight, lineWidth: 1.6))
        } else if theme.requiresPro {
            Text("PRO")
                .font(.system(size: 10, weight: .semibold))
                .tracking(0.8)
                .foregroundStyle(WGTheme.inkLight.opacity(isSelected ? 1 : 0.62))
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .overlay(
                    Capsule().stroke(WGTheme.inkLight.opacity(isSelected ? 1 : 0.45), lineWidth: 1.2)
                )
        } else {
            Text("FREE")
                .font(.system(size: 10, weight: .semibold))
                .tracking(0.8)
                .foregroundStyle(WGTheme.secondaryInkLight)
        }
    }

    // MARK: - Pro footer

    private var showsProFooter: Bool {
        guard let preview = model.previewPaperTheme else { return false }
        return preview.requiresPro && !pro.isEntitled
    }

    private var proFooter: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("Previewing only. Pro keeps this paper across the app, widgets and lock screen.")
                .font(WGTheme.body(12))
                .foregroundStyle(WGTheme.secondaryInkLight)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                showsPaywall = true
            } label: {
                Text("Unlock with Pro")
            }
            .buttonStyle(WGInkButtonStyle())
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(WGTheme.secondaryPaperLight.opacity(0.55))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: - Actions

    private func select(_ theme: PaperTheme) {
        if model.canKeep(theme) {
            model.keepPaperTheme(theme)
        } else {
            model.startPaperPreview(theme)
        }
    }

    private func accessibilityLabel(for theme: PaperTheme, isKept: Bool) -> String {
        let status = isKept ? "selected" : (theme.requiresPro ? "Pro" : "Free")
        return "\(theme.displayName), \(status)"
    }
}

/// 二级按钮：白底墨边，用于“完成”“稍后”这类次行动。
struct WGSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(WGTheme.inkLight)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(WGTheme.cardLight)
            .clipShape(Capsule())
            .overlay(
                Capsule().stroke(WGTheme.inkLight, lineWidth: 1.8)
            )
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// 三级按钮：墨黑实心，只给付费与不可逆动作。
struct WGInkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(WGTheme.cardLight)
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .background(WGTheme.inkLight)
            .clipShape(Capsule())
            .opacity(configuration.isPressed ? 0.82 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
