import SwiftUI

/// 树种页：换的是形态，不是阶段。
/// 解锁读终身累计记录日（Oak 0 / Cherry 30 / Pine 90 / Olive 180），跨年不重锁；
/// 未解锁的卡片只显示还差几天，不做点了没反应的假入口。
struct SpeciesSheet: View {
    @ObservedObject var model: AppModel
    @Environment(\.dismiss) private var dismiss

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    header
                    grid
                    footnote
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
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule()
                .fill(WGTheme.inkLight.opacity(0.25))
                .frame(width: 44, height: 4)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 14)

            Text("Species")
                .font(WGTheme.title(24))
                .foregroundStyle(WGTheme.inkLight)

            Text("A different tree, the same days. Nothing you wrote moves.")
                .font(WGTheme.body(12))
                .foregroundStyle(WGTheme.secondaryInkLight)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
                .padding(.bottom, 16)
        }
    }

    private var grid: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(Species.allCases, id: \.self) { species in
                card(for: species)
            }
        }
    }

    @ViewBuilder
    private func card(for species: Species) -> some View {
        let isSelected = model.species == species
        let isUnlocked = model.isSpeciesUnlocked(species)

        if isUnlocked {
            Button {
                model.selectSpecies(species)
            } label: {
                cardBody(for: species, isSelected: isSelected, isUnlocked: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(species.displayName), \(isSelected ? "selected" : "available")")
            .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        } else {
            cardBody(for: species, isSelected: false, isUnlocked: false)
                .accessibilityLabel("\(species.displayName), unlocks at \(species.requiredLifetimeDays) recorded days")
        }
    }

    private func cardBody(for species: Species, isSelected: Bool, isUnlocked: Bool) -> some View {
        VStack(spacing: 0) {
            Image("\(species.rawValue)-\(model.stage.rawValue)")
                .resizable()
                .scaledToFit()
                .frame(height: 92)
                .saturation(isUnlocked ? 1 : 0)
                .opacity(isUnlocked ? 1 : 0.38)
                .padding(.top, 12)

            Text(species.displayName)
                .font(WGTheme.body(15))
                .foregroundStyle(isUnlocked ? WGTheme.inkLight : WGTheme.secondaryInkLight)
                .padding(.top, 10)

            statusLine(for: species, isSelected: isSelected, isUnlocked: isUnlocked)
                .padding(.top, 3)
                .padding(.bottom, 12)
        }
        .frame(maxWidth: .infinity)
        .background(WGTheme.cardLight)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(
                    WGTheme.inkLight.opacity(isUnlocked ? 1 : 0.22),
                    lineWidth: isSelected ? 2.5 : 1.6
                )
        )
        .overlay(alignment: .topTrailing) {
            if isSelected {
                Image(systemName: "checkmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(WGTheme.inkLight)
                    .frame(width: 20, height: 20)
                    .background(WGTheme.secondaryPaperLight)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(WGTheme.inkLight, lineWidth: 1.4))
                    .padding(9)
            }
        }
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    @ViewBuilder
    private func statusLine(for species: Species, isSelected: Bool, isUnlocked: Bool) -> some View {
        if isSelected {
            Text("Growing now")
                .font(WGTheme.body(11))
                .foregroundStyle(WGTheme.secondaryInkLight)
        } else if isUnlocked {
            Text("Available")
                .font(WGTheme.body(11))
                .foregroundStyle(WGTheme.secondaryInkLight)
        } else {
            let remaining = max(0, species.requiredLifetimeDays - model.lifetimeDays)
            HStack(spacing: 4) {
                Image(systemName: "lock")
                    .font(.system(size: 9, weight: .semibold))
                Text("\(remaining) more days")
                    .font(WGTheme.body(11))
            }
            .foregroundStyle(WGTheme.secondaryInkLight)
        }
    }

    private var footnote: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(model.lifetimeDays) days recorded so far")
                .font(WGTheme.body(12))
                .foregroundStyle(WGTheme.inkLight)

            Text("Trees unlock with lifetime recorded days and stay unlocked every year. Leaves, fruit, stages and history are never affected by a change of tree.")
                .font(WGTheme.body(11))
                .foregroundStyle(WGTheme.secondaryInkLight)
                .fixedSize(horizontal: false, vertical: true)

            if let message = model.speciesErrorMessage {
                Text(message)
                    .font(WGTheme.body(11))
                    .foregroundStyle(WGTheme.secondaryInkLight)
                    .padding(.top, 2)
            }
        }
        .padding(.top, 16)
    }
}
