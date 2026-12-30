import SwiftUI

struct HomeView: View {
    @StateObject private var model = AppModel()
    @State private var draft = ""

    var body: some View {
        ZStack {
            WGTheme.paperLight.ignoresSafeArea()

            VStack(spacing: 24) {
                header
                Spacer(minLength: 0)
                treeImage
                Spacer(minLength: 0)
                writingCard
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)
            .padding(.bottom, 28)
        }
        .onAppear {
            draft = model.todayEntry?.wishText ?? ""
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("\(model.recordedDays) days")
                .font(WGTheme.title(24))
                .foregroundStyle(WGTheme.inkLight)

            Spacer()

            Text(String(model.currentYear))
                .font(WGTheme.body(14))
                .foregroundStyle(WGTheme.secondaryInkLight)
        }
    }

    private var treeImage: some View {
        Image("\(model.species.rawValue)-\(model.stage.rawValue)")
            .resizable()
            .scaledToFit()
            .frame(maxHeight: 360)
            .accessibilityLabel("Your \(model.species.displayName) tree at stage \(model.stage.rawValue)")
    }

    private var writingCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("What do you wish for?", text: $draft, axis: .vertical)
                .lineLimit(2...5)
                .font(WGTheme.body(15))
                .foregroundStyle(WGTheme.inkLight)
                .padding(16)
                .background(WGTheme.cardLight)
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(WGTheme.inkLight, lineWidth: 1.7)
                )

            Button {
                model.saveTodayWish(draft)
            } label: {
                Text(model.todayEntry == nil ? "Make a wish" : "Save changes")
                    .font(WGTheme.body(15))
                    .foregroundStyle(WGTheme.inkLight)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(WGTheme.secondaryPaperLight)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(WGTheme.inkLight, lineWidth: 2)
                    )
            }
            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .opacity(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1)
        }
    }
}
