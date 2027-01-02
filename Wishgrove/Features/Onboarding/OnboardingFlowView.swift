import SwiftUI

/// W1 选树 → W2 提醒 → W3 第一片叶（v9.28/F01/F02/F22/U03–U05）。
/// 首启只有这三屏；`Later` 或挂叶成功后写 `hasCompletedOnboarding`，不再自动播放。
struct OnboardingFlowView: View {
    @ObservedObject var model: AppModel

    @State private var step: Step = .species
    @State private var selectedSpecies: Species = .oak
    @State private var reminder: ReminderChoice = .endOfDay
    @State private var isWorking = false

    @State private var wishText = ""
    @State private var mood = "Okay"
    @State private var moodPickerOpen = false
    @State private var isSubmitting = false
    @FocusState private var editorFocused: Bool

    private enum Step { case species, reminder, firstLeaf }

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    private let moodOptions: [(name: String, color: Color)] = [
        ("Rough", Color(red: 0x5C / 255, green: 0x6E / 255, blue: 0x43 / 255)),
        ("Low", Color(red: 0x8F / 255, green: 0xA0 / 255, blue: 0x6B / 255)),
        ("Okay", Color(red: 0x7A / 255, green: 0x9A / 255, blue: 0x5E / 255)),
        ("Good", Color(red: 0x9D / 255, green: 0xBB / 255, blue: 0x4E / 255)),
        ("Great", Color(red: 0xCB / 255, green: 0x7C / 255, blue: 0x46 / 255))
    ]

    var body: some View {
        ZStack {
            WGTheme.paper(for: model.paperTheme).ignoresSafeArea()

            VStack(spacing: 0) {
                content
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                bottomBar
                    .padding(.horizontal, 24)
                    .padding(.bottom, 28)
            }
        }
        .onAppear {
            selectedSpecies = model.species
            wishText = model.todayDraftText()
            mood = model.todayDraftMood()
        }
    }

    // MARK: - Content switch

    @ViewBuilder
    private var content: some View {
        switch step {
        case .species:
            speciesStep
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                        removal: .move(edge: .leading).combined(with: .opacity)))
        case .reminder:
            reminderStep
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                        removal: .move(edge: .leading).combined(with: .opacity)))
        case .firstLeaf:
            firstLeafStep
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                        removal: .move(edge: .leading).combined(with: .opacity)))
        }
    }

    @ViewBuilder
    private var bottomBar: some View {
        switch step {
        case .species:
            Button {
                continueFromSpecies()
            } label: {
                Text("Continue")
            }
            .buttonStyle(WGPrimaryButtonStyle())

        case .reminder:
            VStack(spacing: 10) {
                Button {
                    Task { await continueFromReminder() }
                } label: {
                    Text("Continue")
                }
                .buttonStyle(WGPrimaryButtonStyle())
                .disabled(isWorking)
                .opacity(isWorking ? 0.5 : 1)

                Button {
                    model.skipReminder()
                    go(.firstLeaf)
                } label: {
                    Text("Not now")
                        .font(WGTheme.body(13))
                        .foregroundStyle(WGTheme.secondaryInkLight)
                }
                .buttonStyle(.plain)
                .disabled(isWorking)
            }

        case .firstLeaf:
            VStack(spacing: 10) {
                Button {
                    submitFirstLeaf()
                } label: {
                    Text("Hang this leaf")
                }
                .buttonStyle(WGPrimaryButtonStyle())
                .disabled(trimmedWish.isEmpty || isSubmitting)
                .opacity((trimmedWish.isEmpty || isSubmitting) ? 0.42 : 1)

                Button {
                    saveDraftAndFinish()
                } label: {
                    Text("Later")
                        .font(WGTheme.body(13))
                        .foregroundStyle(WGTheme.secondaryInkLight)
                }
                .buttonStyle(.plain)
                .disabled(isSubmitting)
            }
        }
    }

    // MARK: - W1 Species

    private var speciesStep: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                Text("A tree for your year")
                    .font(WGTheme.title(27))
                    .foregroundStyle(WGTheme.inkLight)
                    .padding(.top, 34)

                Text("Pick the one you want to grow with.")
                    .font(WGTheme.body(13))
                    .foregroundStyle(WGTheme.secondaryInkLight)
                    .padding(.top, 6)
                    .padding(.bottom, 20)

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(Species.allCases, id: \.self) { species in
                        speciesCard(species)
                    }
                }

                // R04：不得承诺任意切换未解锁树。
                Text("All four trees are yours to try first. More unlock as your days grow.")
                    .font(WGTheme.body(11))
                    .foregroundStyle(WGTheme.secondaryInkLight)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 16)

                if let message = model.speciesErrorMessage {
                    Text(message)
                        .font(WGTheme.body(11))
                        .foregroundStyle(WGTheme.secondaryInkLight)
                        .padding(.top, 8)
                }
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 24)
        }
    }

    private func speciesCard(_ species: Species) -> some View {
        let isSelected = selectedSpecies == species
        return Button {
            withAnimation(.easeOut(duration: 0.15)) { selectedSpecies = species }
        } label: {
            VStack(spacing: 0) {
                Image("\(species.rawValue)-t4")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 104)
                    .padding(.top, 14)

                Text(species.displayName)
                    .font(WGTheme.body(15))
                    .foregroundStyle(WGTheme.inkLight)
                    .padding(.top, 8)

                Text("at day 365")
                    .font(WGTheme.body(11))
                    .foregroundStyle(WGTheme.secondaryInkLight)
                    .padding(.top, 2)
                    .padding(.bottom, 13)
            }
            .frame(maxWidth: .infinity)
            .background(WGTheme.cardLight)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(WGTheme.inkLight, lineWidth: isSelected ? 2.5 : 1.6)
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
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(species.displayName), at day 365")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    private func continueFromSpecies() {
        guard model.chooseOnboardingSpecies(selectedSpecies) else { return }
        go(.reminder)
    }

    // MARK: - W2 Reminder

    private var reminderStep: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                Text("A gentle reminder")
                    .font(WGTheme.title(27))
                    .foregroundStyle(WGTheme.inkLight)
                    .padding(.top, 34)

                Text("One quiet nudge to hang today's leaf. You can change it later.")
                    .font(WGTheme.body(13))
                    .foregroundStyle(WGTheme.secondaryInkLight)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 6)
                    .padding(.bottom, 22)

                VStack(spacing: 10) {
                    ForEach(ReminderChoice.allCases) { choice in
                        reminderRow(choice)
                    }
                }
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 24)
        }
    }

    private func reminderRow(_ choice: ReminderChoice) -> some View {
        let isSelected = reminder == choice
        return Button {
            withAnimation(.easeOut(duration: 0.12)) { reminder = choice }
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(choice.title)
                        .font(WGTheme.body(15))
                        .foregroundStyle(WGTheme.inkLight)
                    if let timeText = choice.timeText {
                        Text(timeText)
                            .font(WGTheme.body(12))
                            .foregroundStyle(WGTheme.secondaryInkLight)
                    }
                }

                Spacer()

                Circle()
                    .stroke(WGTheme.inkLight, lineWidth: 1.8)
                    .frame(width: 20, height: 20)
                    .overlay {
                        if isSelected {
                            Circle()
                                .fill(WGTheme.inkLight)
                                .frame(width: 10, height: 10)
                        }
                    }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 15)
            .background(WGTheme.cardLight)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(WGTheme.inkLight, lineWidth: isSelected ? 2.4 : 1.6)
            )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    private func continueFromReminder() async {
        isWorking = true
        await model.enableReminder(reminder)
        isWorking = false
        go(.firstLeaf)
    }

    // MARK: - W3 First leaf

    private var firstLeafStep: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                Image("\(model.species.rawValue)-t4")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 190)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 18)

                Text("What do you want to remember about today?")
                    .font(WGTheme.title(22))
                    .foregroundStyle(WGTheme.inkLight)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 8)

                editorField
                    .padding(.top, 14)

                moodRow
                    .padding(.top, 16)

                if let message = model.saveErrorMessage {
                    Text(message)
                        .font(WGTheme.body(11))
                        .foregroundStyle(WGTheme.secondaryInkLight)
                        .padding(.top, 10)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                editorFocused = true
            }
        }
        .onChange(of: wishText) { newValue in
            model.saveTodayDraft(text: newValue, mood: mood)
        }
        .onChange(of: mood) { newValue in
            model.saveTodayDraft(text: wishText, mood: newValue)
        }
    }

    private var editorField: some View {
        ZStack(alignment: .topLeading) {
            if wishText.isEmpty {
                Text("A small moment, a wish, or how today felt…")
                    .font(WGTheme.body(15))
                    .foregroundStyle(WGTheme.inkLight.opacity(0.32))
                    .padding(.top, 10)
                    .allowsHitTesting(false)
            }

            TextField("", text: $wishText, axis: .vertical)
                .font(WGTheme.body(15))
                .foregroundStyle(WGTheme.inkLight)
                .focused($editorFocused)
                .lineLimit(2...6)
                .padding(.vertical, 10)
        }
        .frame(minHeight: 72, alignment: .top)
        .padding(.horizontal, 14)
        .background(WGTheme.cardLight)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(WGTheme.inkLight, lineWidth: 1.8)
        )
    }

    private var moodRow: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(.easeOut(duration: 0.15)) { moodPickerOpen.toggle() }
            } label: {
                HStack(spacing: 8) {
                    Circle()
                        .fill(moodColor(mood))
                        .frame(width: 12, height: 12)
                    Text("Mood · \(mood)")
                        .font(WGTheme.body(13))
                        .foregroundStyle(WGTheme.inkLight)
                    Text("Change")
                        .font(WGTheme.body(13))
                        .foregroundStyle(WGTheme.secondaryInkLight)
                        .underline()
                    Spacer()
                }
            }
            .buttonStyle(.plain)

            if moodPickerOpen {
                HStack(spacing: 14) {
                    ForEach(moodOptions, id: \.name) { option in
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

    private func moodColor(_ name: String) -> Color {
        moodOptions.first(where: { $0.name == name })?.color ?? WGTheme.secondaryInkLight
    }

    private var trimmedWish: String {
        wishText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func submitFirstLeaf() {
        guard !trimmedWish.isEmpty, !isSubmitting else { return }
        isSubmitting = true
        if model.saveFirstWish(trimmedWish, mood: mood) {
            model.completeOnboarding()
        } else {
            isSubmitting = false
        }
    }

    private func saveDraftAndFinish() {
        model.saveTodayDraft(text: wishText, mood: mood)
        model.completeOnboarding()
    }

    private func go(_ next: Step) {
        withAnimation(.easeOut(duration: 0.22)) { step = next }
    }
}
