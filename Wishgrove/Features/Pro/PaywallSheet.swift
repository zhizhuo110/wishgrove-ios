import StoreKit
import SwiftUI

/// G1 付费墙：两栏权益 + 三档价格 + 合规入口。
/// 价格全部来自 StoreKit；商品没加载出来时显示破折号，绝不回退成写死的金额。
struct PaywallSheet: View {
    @ObservedObject var pro = ProStore.shared
    @Environment(\.dismiss) private var dismiss

    @State private var selectedID = ProStore.yearlyID

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    header
                    benefits
                    divider
                    plans
                    footnote
                    restoreRow
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            footer
        }
        .padding(.horizontal, 22)
        .padding(.top, 12)
        .padding(.bottom, 20)
        .background(WGTheme.cardLight.ignoresSafeArea())
        .task {
            await pro.loadIfNeeded()
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule()
                .fill(WGTheme.inkLight.opacity(0.25))
                .frame(width: 44, height: 4)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 14)

            Text("Two kinds of Pro")
                .font(WGTheme.title(24))
                .foregroundStyle(WGTheme.inkLight)

            Text("One you see every day. One you open once a year.")
                .font(WGTheme.body(12))
                .foregroundStyle(WGTheme.secondaryInkLight)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
                .padding(.bottom, 16)
        }
    }

    // MARK: - Benefits

    private var benefits: some View {
        HStack(alignment: .top, spacing: 9) {
            benefitCard(
                label: "Every day",
                items: [
                    ("Any paper, or keep one", "Widgets follow it"),
                    ("Bird visits & ambience", "Free only passes by"),
                    ("Past groves side by side", "Rings stay free")
                ]
            )

            benefitCard(
                label: "Once a year",
                items: [
                    ("PDF yearbook", "Free copy is watermarked"),
                    ("Full yearly review", "Base summary stays free")
                ]
            )
        }
    }

    private func benefitCard(label: String, items: [(String, String)]) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(label.uppercased())
                .font(.system(size: 10, weight: .bold))
                .tracking(0.9)
                .foregroundStyle(WGTheme.inkLight)

            ForEach(items, id: \.0) { item in
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.0)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(WGTheme.inkLight)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(item.1)
                        .font(WGTheme.body(11))
                        .foregroundStyle(WGTheme.secondaryInkLight)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(WGTheme.cardLight)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(WGTheme.inkLight, lineWidth: 1.6)
        )
    }

    private var divider: some View {
        Rectangle()
            .fill(WGTheme.inkLight.opacity(0.18))
            .frame(height: 1)
            .padding(.vertical, 14)
    }

    // MARK: - Plans

    private var plans: some View {
        VStack(spacing: 9) {
            planRow(
                id: ProStore.lifetimeID,
                title: "Lifetime",
                note: "One payment · current Pro for good",
                badge: "Best value"
            )

            planRow(
                id: ProStore.yearlyID,
                title: "Yearly",
                note: trialNote ?? "Billed once a year",
                badge: nil
            )

            planRow(
                id: ProStore.monthlyID,
                title: "Monthly",
                note: "Cancel anytime · no weekly plan",
                badge: nil
            )
        }
    }

    private var trialNote: String? {
        guard let product = pro.product(id: ProStore.yearlyID) else { return nil }
        return ProStore.introTrialText(for: product)
    }

    private func planRow(id: String, title: String, note: String, badge: String?) -> some View {
        let isSelected = selectedID == id
        let product = pro.product(id: id)

        return Button {
            selectedID = id
        } label: {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(WGTheme.inkLight)

                        if let badge {
                            Text(badge.uppercased())
                                .font(.system(size: 9, weight: .bold))
                                .tracking(0.7)
                                .foregroundStyle(WGTheme.secondaryInkLight)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .overlay(
                                    Capsule().stroke(WGTheme.inkLight.opacity(0.35), lineWidth: 1)
                                )
                        }
                    }

                    Text(note)
                        .font(WGTheme.body(11))
                        .foregroundStyle(WGTheme.secondaryInkLight)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 6)

                Text(product?.displayPrice ?? "—")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(WGTheme.inkLight)
                    .monospacedDigit()
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isSelected ? WGTheme.secondaryPaperLight.opacity(0.55) : WGTheme.cardLight)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(WGTheme.inkLight, lineWidth: isSelected ? 2.5 : 1.6)
            )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    // MARK: - Footnote & restore

    private var footnote: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Leaves, fruit, history, species, mood, backup and sync are never locked. Records and export don't depend on yearly updates.")
                .font(WGTheme.body(11))
                .foregroundStyle(WGTheme.secondaryInkLight)
                .fixedSize(horizontal: false, vertical: true)

            if pro.didFailLoading {
                Text("Prices aren't available right now. Check your connection and reopen this page.")
                    .font(WGTheme.body(11))
                    .foregroundStyle(WGTheme.inkLight)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let message = pro.message {
                Text(message)
                    .font(WGTheme.body(11))
                    .foregroundStyle(WGTheme.inkLight)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.top, 10)
    }

    private var restoreRow: some View {
        HStack(spacing: 14) {
            Button {
                Task { await pro.restore() }
            } label: {
                Text("Restore purchase")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(WGTheme.inkLight)
                    .underline()
            }
            .buttonStyle(.plain)
            .disabled(pro.isLoading)

            if pro.isLoading {
                ProgressView()
                    .controlSize(.small)
            }

            Spacer()
        }
        .padding(.top, 12)
    }

    // MARK: - Footer

    private var footer: some View {
        VStack(spacing: 8) {
            Button {
                purchase()
            } label: {
                Text(ctaTitle)
            }
            .buttonStyle(WGInkButtonStyle())
            .disabled(pro.isPurchasing || pro.product(id: selectedID) == nil)
            .opacity(pro.isPurchasing || pro.product(id: selectedID) == nil ? 0.55 : 1)

            Button {
                dismiss()
            } label: {
                Text("Not now")
            }
            .buttonStyle(WGSecondaryButtonStyle())
        }
        .padding(.top, 12)
    }

    private var ctaTitle: String {
        if pro.isPurchasing { return "Working…" }

        switch selectedID {
        case ProStore.lifetimeID:
            return "Buy lifetime"
        case ProStore.yearlyID:
            return trialNote == nil ? "Subscribe yearly" : "Start free trial"
        default:
            return "Subscribe monthly"
        }
    }

    private func purchase() {
        guard let product = pro.product(id: selectedID) else { return }
        Task {
            let succeeded = await pro.purchase(product)
            if succeeded {
                dismiss()
            }
        }
    }
}
