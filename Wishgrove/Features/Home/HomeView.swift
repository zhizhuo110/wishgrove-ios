import SwiftUI

/// 写叶/补记目标逻辑日。
struct EditorTarget: Identifiable, Equatable {
    let key: String
    var id: String { key }
}

struct DetailTarget: Identifiable, Equatable {
    let entryID: UUID
    var id: UUID { entryID }
}

struct HomeView: View {
    @StateObject private var model: AppModel
    @StateObject private var lockManager: AppLockManager
    @StateObject private var pro = ProStore.shared
    @Environment(\.scenePhase) private var scenePhase

    @State private var editorTarget: EditorTarget?
    @State private var isPaperPresented = false
    @State private var isSpeciesPresented = false
    @State private var isSettingsOpen = false
    @State private var isPaywallPresented = false
    @State private var detailTarget: DetailTarget?
    @State private var isStripPresented = false
    @State private var isBackfillPickerPresented = false

    init() {
        let appModel = AppModel()
        _model = StateObject(wrappedValue: appModel)
        _lockManager = StateObject(
            wrappedValue: AppLockManager(enabled: appModel.appLockEnabled)
        )
    }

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
                    lockManager: lockManager,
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
        .sheet(item: $editorTarget) { target in
            WishEditorSheet(
                model: model,
                targetKey: target.key,
                onSaved: { savedKey in
                    // U09：补记保存后定位到对应日期叶详情；当天仍回到树场景。
                    guard savedKey != model.todayKey else { return }
                    openDetail(forKey: savedKey)
                }
            )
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
        .sheet(item: $detailTarget) { target in
            let entryID = target.entryID
            LeafDetailSheet(
                model: model,
                entryID: entryID,
                onEdit: { logicalDate in openEditor(for: logicalDate) }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.hidden)
        }
        .sheet(isPresented: $isStripPresented) {
            YearStripSheet(
                model: model,
                onOpenEntry: { id in openDetail(id) },
                onBackfill: { key in openEditor(for: key) },
                onPickEarlier: { openBackfillPicker() }
            )
            .presentationDetents([.height(372)])
            .presentationDragIndicator(.hidden)
        }
        .sheet(isPresented: $isBackfillPickerPresented) {
            BackfillPickerSheet(
                model: model,
                onOpenEntry: { id in openDetail(id) },
                onWriteDay: { key in openEditor(for: key) }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.hidden)
        }
        .overlay {
            if !model.hasCompletedOnboarding {
                OnboardingFlowView(model: model)
                    .transition(.opacity)
            }
        }
        .overlay {
            if model.appLockEnabled && lockManager.shouldCover {
                if lockManager.isLocked {
                    AppLockView(lockManager: lockManager)
                        .transition(.opacity)
                } else {
                    AppMaskView()
                }
            }
        }
        .animation(.easeOut(duration: 0.25), value: model.hasCompletedOnboarding)
        .task {
            await pro.refreshEntitlements()
            syncProCache()
        }
        .onChange(of: pro.isEntitled) { _ in
            syncProCache()
        }
        .onChange(of: pro.activeProductID) { _ in
            syncProCache()
        }
        .onChange(of: pro.expirationDate) { _ in
            syncProCache()
        }
        .onChange(of: scenePhase) { phase in
            lockManager.handleScenePhase(phase, enabled: model.appLockEnabled)
        }
        .onChange(of: lockManager.isLocked) { locked in
            // 超时回前台时关闭可能仍在的编辑/详情弹层，避免锁层之下残留内容。
            guard locked else { return }
            editorTarget = nil
            detailTarget = nil
            isStripPresented = false
            isBackfillPickerPresented = false
            isPaperPresented = false
            isSpeciesPresented = false
            isPaywallPresented = false
            isSettingsOpen = false
        }
    }

    private func syncProCache() {
        model.syncProEntitlementCache(
            isPro: pro.isEntitled,
            productID: pro.activeProductID,
            expirationDate: pro.expirationDate
        )
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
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

            // U01/R05：Day N 是有效记录日；done 包含 come true。
            Text(headerStatus)
                .font(WGTheme.body(12))
                .foregroundStyle(WGTheme.secondaryInkLight)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Spacer(minLength: 0)
        }
    }

    private var headerStatus: String {
        let counts = model.fruitCounts
        return "Day \(model.recordedDays) · \(counts.doneCount) done · \(counts.comeTrueCount) come true"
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

    /// 从详情/折叠条关闭后再弹编辑器，避免同一 runloop 内 sheet 切换冲突。
    private func openEditor(for key: String) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            editorTarget = EditorTarget(key: key)
        }
    }

    private func openDetail(_ entryID: UUID) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            detailTarget = DetailTarget(entryID: entryID)
        }
    }

    private func openDetail(forKey key: String) {
        guard let entryID = model.entry(on: key)?.id else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            detailTarget = DetailTarget(entryID: entryID)
        }
    }

    private func openBackfillPicker() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            isBackfillPickerPresented = true
        }
    }

    private var treeImage: some View {
        TreeLayerView(
            assetName: model.stage.bareAssetName(for: model.species),
            slots: LeafSlotTable.points(for: model.species.rawValue),
            leaves: model.currentYearSlots,
            recommendedSlot: model.todayEntry == nil ? model.recommendedSlot : nil,
            onTapLeaf: { id in openDetail(id) }
        )
        .frame(maxWidth: .infinity)
        .frame(height: 350)
        .padding(.horizontal, 26)
    }

    private var bottomArea: some View {
        VStack(spacing: 10) {
            // U01 固定顺序：365 折叠条 → 今日状态行 → 唯一主行动。
            yearStripBar

            Text(todayCaption)
                .font(WGTheme.body(12))
                .foregroundStyle(WGTheme.secondaryInkLight)
                .multilineTextAlignment(.center)
                .lineLimit(1)
                .truncationMode(.tail)

            if model.todayEntry == nil {
                Button {
                    editorTarget = EditorTarget(key: model.todayKey)
                } label: {
                    Text("Write today's leaf")
                }
                .buttonStyle(WGPrimaryButtonStyle())
            } else {
                Button {
                    guard let id = model.todayEntry?.id else { return }
                    detailTarget = DetailTarget(entryID: id)
                } label: {
                    Text("See today's leaf")
                }
                .buttonStyle(WGPrimaryButtonStyle())

                Button {
                    editorTarget = EditorTarget(key: model.todayKey)
                } label: {
                    Text("Edit")
                }
                .buttonStyle(WGSecondaryButtonStyle())
            }
        }
    }

    /// U07：收起态一条窄纸，显示年度天数、已填数与细进度。
    private var yearStripBar: some View {
        let total = max(model.yearDayKeys.count, 1)
        let filled = model.recordedDays
        let fraction = min(1, CGFloat(filled) / CGFloat(total))

        return Button {
            isStripPresented = true
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("\(total) days this year · \(filled) filled")
                        .font(WGTheme.body(11))
                        .foregroundStyle(WGTheme.secondaryInkLight)
                    Spacer()
                    Image(systemName: "chevron.up")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(WGTheme.secondaryInkLight)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(WGTheme.inkLight.opacity(0.12))
                        Capsule()
                            .fill(WGTheme.leaf)
                            .frame(width: max(4, geo.size.width * fraction))
                    }
                }
                .frame(height: 4)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(WGTheme.cardLight.opacity(0.8))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(WGTheme.inkLight.opacity(0.5), lineWidth: 1.4)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open the \(total)-day strip, \(filled) filled")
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
