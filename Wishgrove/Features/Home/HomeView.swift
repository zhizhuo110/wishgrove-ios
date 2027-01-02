import SwiftUI

struct HomeView: View {
    @StateObject private var model = AppModel()
    @State private var isEditorPresented = false
    @State private var isPaperPresented = false
    @State private var isSpeciesPresented = false
    @State private var isSettingsOpen = false
    @State private var isPaywallPresented = false
    @State private var isDetailPresented = false

    var body: some View {
        ZStack(alignment: .leading) {
            WGTheme.paper(for: model.displayedPaperTheme).ignoresSafeArea()

            VStack(spacing: 0) {
                header
                    .padding(.horizontal, 22)
                    .padding(.top, 10)

                Spacer(minLength: 8)

                treeImage

                Spacer(minLength: 8)

                bottomArea
                    .padding(.horizontal, 26)
                    .padding(.bottom, 24)
            }

            if isSettingsOpen {
                Color.black.opacity(0.16)
                    .ignoresSafeArea()
                    .transition(.opacity)
                    .onTapGesture { closeSettings() }

                SettingsDrawer(
                    model: model,
                    onClose: { closeSettings() },
                    onOpenPaper: { openPaperFromSettings() },
                    onOpenSpecies: { openSpeciesFromSettings() },
                    onOpenPro: { openProFromSettings() }
                )
                .ignoresSafeArea(edges: .bottom)
                .transition(.move(edge: .leading))
            }
        }
        .animation(.easeOut(duration: 0.22), value: isSettingsOpen)
        .sheet(isPresented: $isEditorPresented) {
            WishEditorSheet(model: model)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.hidden)
        }
        .sheet(isPresented: $isPaperPresented, onDismiss: {
            model.clearPaperPreview()
        }) {
            PaperThemeSheet(model: model)
                .presentationDetents([.large])
                .presentationDragIndicator(.hidden)
        }
        .sheet(isPresented: $isSpeciesPresented) {
            SpeciesSheet(model: model)
                .presentationDetents([.large])
                .presentationDragIndicator(.hidden)
        }
        .sheet(isPresented: $isPaywallPresented) {
            PaywallSheet()
                .presentationDetents([.large])
                .presentationDragIndicator(.hidden)
        }
        .sheet(isPresented: $isDetailPresented) {
            if let entryID = model.todayEntry?.id {
                LeafDetailSheet(
                    model: model,
                    entryID: entryID,
                    onEdit: { openEditorFromDetail() }
                )
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.hidden)
            }
        }
        .overlay {
            if !model.hasCompletedOnboarding {
                OnboardingFlowView(model: model)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.25), value: model.hasCompletedOnboarding)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 10) {
            Button {
                isSettingsOpen = true
            } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(WGTheme.inkLight)
                    .frame(width: 30, height: 30)
                    .background(WGTheme.cardLight.opacity(0.72))
                    .clipShape(Circle())
                    .overlay(
                        Circle().stroke(WGTheme.inkLight, lineWidth: 2)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Settings")

            VStack(alignment: .leading, spacing: 3) {
                Text("Wishgrove")
                    .font(WGTheme.title(17))
                    .foregroundStyle(WGTheme.inkLight)

                Text("\(model.recordedDays) days")
                    .font(WGTheme.body(12))
                    .foregroundStyle(WGTheme.secondaryInkLight)
            }

            Spacer()

            Text(String(model.currentYear))
                .font(WGTheme.body(12))
                .foregroundStyle(WGTheme.inkLight)
                .padding(.horizontal, 11)
                .padding(.vertical, 5)
                .background(WGTheme.cardLight.opacity(0.72))
                .clipShape(Capsule())
                .overlay(
                    Capsule().stroke(WGTheme.inkLight, lineWidth: 2)
                )
        }
    }

    private func closeSettings() {
        isSettingsOpen = false
    }

    private func openPaperFromSettings() {
        isSettingsOpen = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            isPaperPresented = true
        }
    }

    private func openSpeciesFromSettings() {
        isSettingsOpen = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            isSpeciesPresented = true
        }
    }

    private func openProFromSettings() {
        isSettingsOpen = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            isPaywallPresented = true
        }
    }

    private func openEditorFromDetail() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            isEditorPresented = true
        }
    }

    private var treeImage: some View {
        TreeLayerView(
            assetName: model.stage.bareAssetName(for: model.species),
            slots: LeafSlotTable.points(for: model.species.rawValue),
            leaves: model.currentYearSlots,
            recommendedSlot: model.todayEntry == nil ? model.recommendedSlot : nil
        )
        .frame(maxWidth: .infinity)
        .frame(height: 400)
        .padding(.horizontal, 26)
    }

    private var bottomArea: some View {
        VStack(spacing: 9) {
            if model.todayEntry == nil {
                Button {
                    isEditorPresented = true
                } label: {
                    Text("Write today's leaf")
                }
                .buttonStyle(WGPrimaryButtonStyle())
            } else {
                Button {
                    isDetailPresented = true
                } label: {
                    Text("See today's leaf")
                }
                .buttonStyle(WGPrimaryButtonStyle())

                Button {
                    isEditorPresented = true
                } label: {
                    Text("Edit")
                }
                .buttonStyle(WGSecondaryButtonStyle())
            }

            Text(todayCaption)
                .font(WGTheme.body(12))
                .foregroundStyle(WGTheme.secondaryInkLight)
                .multilineTextAlignment(.center)
                .lineLimit(1)
                .truncationMode(.tail)
        }
    }

    /// U06/R18：空态固定提示；已写显示愿望首句，异常空正文才用兜底句。
    private var todayCaption: String {
        guard let entry = model.todayEntry else {
            return "Today's leaf is still empty."
        }
        let text = entry.wishText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return "Today, you wrote." }

        let firstLine = text
            .components(separatedBy: .newlines)
            .first?
            .trimmingCharacters(in: .whitespaces) ?? text
        return firstLine.isEmpty ? "Today, you wrote." : firstLine
    }
}

struct WGPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(WGTheme.inkLight)
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(WGTheme.cardLight)
            .clipShape(Capsule())
            .overlay(
                Capsule().stroke(WGTheme.inkLight, lineWidth: 2.5)
            )
            .shadow(color: WGTheme.inkLight.opacity(0.28), radius: 0, x: 0, y: 3)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .offset(y: configuration.isPressed ? 2 : 0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
