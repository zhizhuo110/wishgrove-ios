import StoreKit
import SwiftUI

/// G1/R09 付费墙：M1 只展示当前真正可用的 Pro 权益（额外纸色）。
/// 价格、试用与周期全部来自 StoreKit；未加载时禁用购买，不回退写死金额。
struct PaywallSheet: View {
    @ObservedObject var pro = ProStore.shared
    @Environment(\.dismiss) private var dismiss

    @State private var selectedID = ProStore.yearlyID
    @State private var showsPrivacy = false

    private static let eulaURL = URL(
        string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/"
    )

    var body: some View {
        Group {
            if pro.isEntitled {
                activeView
            } else {
                purchaseView
            }
        }
        .padding(.horizontal, 22)
        .padding(.top, 12)
        .padding(.bottom, 20)
        .background(WGTheme.cardLight.ignoresSafeArea())
        .task {
            await pro.loadIfNeeded()
        }
        .sheet(isPresented: $showsPrivacy) {
            PrivacyInfoSheet()
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.hidden)
        }
    }

    // MARK: - Active

    private var activeView: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule()
                .fill(WGTheme.inkLight.opacity(0.25))
                .frame(width: 44, height: 4)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 16)

            Text("Pro is active")
                .font(WGTheme.title(24))
                .foregroundStyle(WGTheme.inkLight)

            Text("Warm Linen and Morning Air are unlocked. Choose them anytime from Paper.")
                .font(WGTheme.body(12))
                .foregroundStyle(WGTheme.secondaryInkLight)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 6)

            Spacer()

            Button {
                dismiss()
            } label: {
                Text("Done")
            }
            .buttonStyle(WGPrimaryButtonStyle())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Purchase

    private var purchaseView: some View {
        VStack(spacing: 0) {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    header
                    benefits
                    divider
                    plans
                    messages
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            footer
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule()
                .fill(WGTheme.inkLight.opacity(0.25))
                .frame(width: 44, height: 4)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 14)

            Text("More paper for your tree")
                .font(WGTheme.title(24))
                .foregroundStyle(WGTheme.inkLight)

            Text("Pro currently adds Warm Linen and Morning Air. Writing, leaves, fruit, history, species, reminders and App Lock stay free.")
                .font(WGTheme.body(12))
                .foregroundStyle(WGTheme.secondaryInkLight)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
                .padding(.bottom, 16)
        }
    }

    private var benefits: some View {
        HStack(alignment: .top, spacing: 9) {
            benefitCard(
                label: "Pro now",
                items: [
                    ("Two extra papers", "Warm Linen and Morning Air"),
                    ("Kept across the app", "Your choice stays selected")
                ]
            )

            benefitCard(
                label: "Always free",
                items: [
                    ("One leaf per real day", "Backfill within 7 days"),
                    ("Your tree and history", "Species, reminders and lock")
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

    @ViewBuilder
    private var messages: some View {
        VStack(alignment: .leading, spacing: 7) {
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

            restoreAndLegalRow
        }
        .padding(.top, 12)
    }

    private var restoreAndLegalRow: some View {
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

            if let eulaURL = Self.eulaURL {
                Link("Terms", destination: eulaURL)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(WGTheme.secondaryInkLight)
            }

            Button("Privacy") {
                showsPrivacy = true
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(WGTheme.secondaryInkLight)
        }
        .padding(.top, 4)
    }

    private var footer: some View {
        VStack(spacing: 8) {
            Text(purchaseDisclosure)
                .font(WGTheme.body(10.5))
                .foregroundStyle(WGTheme.secondaryInkLight)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                purchase()
            } label: {
                Text(ctaTitle)
            }
            .buttonStyle(WGInkButtonStyle())
            .disabled(pro.isPurchasing || selectedProduct == nil)
            .opacity(pro.isPurchasing || selectedProduct == nil ? 0.55 : 1)

            Button {
                dismiss()
            } label: {
                Text("Not now")
            }
            .buttonStyle(WGSecondaryButtonStyle())
        }
        .padding(.top, 12)
    }

    private var selectedProduct: Product? {
        pro.product(id: selectedID)
    }

    private var purchaseDisclosure: String {
        guard let product = selectedProduct else {
            return "Prices aren't available yet. Please check your connection and reopen Wishgrove Pro."
        }

        let price = product.displayPrice
        switch selectedID {
        case ProStore.lifetimeID:
            return "One-time payment of \(price). No subscription and no recurring charge."

        case ProStore.yearlyID:
            if let trial = ProStore.introTrialText(for: product) {
                return "After the \(trial), your Apple ID is charged \(price) per year. The subscription renews automatically unless canceled at least 24 hours before the trial ends. Cancel anytime in App Store account settings."
            }
            return "Your Apple ID is charged \(price) per year. It renews automatically unless canceled at least 24 hours before the current year ends. Manage or cancel in App Store account settings."

        default:
            return "Your Apple ID is charged \(price) per month. It renews automatically unless canceled at least 24 hours before the current month ends. Manage or cancel in App Store account settings."
        }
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
        guard let product = selectedProduct else { return }
        Task {
            let succeeded = await pro.purchase(product)
            if succeeded {
                dismiss()
            }
        }
    }
}
