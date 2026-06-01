import SwiftUI
import ParadoxUI

struct PriorityUpgradeView: View {
    @Environment(\.paradoxTheme) var theme
    @Environment(\.dismiss) var dismiss

    @State private var isPurchasing = false
    @State private var isRestoring = false
    @State private var errorMessage: String?

    private let purchaseService = PurchaseService.shared

    var body: some View {
        VStack(spacing: 0) {
            ParadoxNavigationBar(
                title: "",
                leading: {
                    Button("Close") { dismiss() }.buttonStyle(.paradoxLink)
                }
            )

            ScrollView {
                VStack(spacing: theme.spacing.xl) {

                    // Hero
                    VStack(spacing: theme.spacing.md) {
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 56))
                            .foregroundStyle(theme.color.accent.primary)

                        Text("Priority Profile")
                            .paradoxText(theme.typography.titleLarge)
                            .foregroundStyle(theme.color.text.primary)

                        Text("Move to the front of the line. Your profile appears before non-priority athletes in every scout's feed.")
                            .paradoxText(theme.typography.body)
                            .foregroundStyle(theme.color.text.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, theme.spacing.xxxl)
                    }
                    .padding(.top, theme.spacing.xl)

                    // Benefits
                    ParadoxCard {
                        VStack(alignment: .leading, spacing: theme.spacing.lg) {
                            benefitRow(
                                icon: "arrow.up.circle.fill",
                                title: "Move to the Front",
                                detail: "Jump ahead of non-priority athletes in every scout's feed."
                            )
                            Divider()
                            benefitRow(
                                icon: "arrow.clockwise",
                                title: "Cancel Anytime",
                                detail: "No contracts. Manage your subscription in iOS Settings."
                            )
                        }
                    }
                    .padding(.horizontal, theme.spacing.xl)

                    // Price block
                    VStack(spacing: theme.spacing.sm) {
                        Text("$4.99")
                            .font(.system(size: 44, weight: .bold))
                            .foregroundStyle(theme.color.text.primary)
                        Text("per month")
                            .paradoxText(theme.typography.body)
                            .foregroundStyle(theme.color.text.tertiary)
                    }

                    if let error = errorMessage {
                        Text(error)
                            .paradoxText(theme.typography.bodySmall)
                            .foregroundStyle(theme.color.status.error)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, theme.spacing.xl)
                    }

                    // CTA
                    VStack(spacing: theme.spacing.md) {
                        Button("Get Priority — $4.99/mo") {
                            Task { await purchase() }
                        }
                        .buttonStyle(.paradoxPrimary)
                        .controlSize(.large)
                        .paradoxLoading(isPurchasing)
                        .disabled(isPurchasing || isRestoring)

                        Button("Restore Purchases") {
                            Task { await restore() }
                        }
                        .buttonStyle(.paradoxLink)
                        .paradoxLoading(isRestoring)
                        .disabled(isPurchasing || isRestoring)
                    }
                    .padding(.horizontal, theme.spacing.xl)

                    Text("Subscriptions renew automatically. Cancel anytime in your iPhone Settings → Apple ID → Subscriptions.")
                        .paradoxText(theme.typography.micro)
                        .foregroundStyle(theme.color.text.tertiary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, theme.spacing.xxxl)

                    Spacer(minLength: theme.spacing.xxxl)
                }
            }
        }
        .background(theme.color.background.primary.ignoresSafeArea())
    }

    // MARK: - Sub Views

    private func benefitRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: theme.spacing.md) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(theme.color.accent.primary)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: theme.spacing.xs) {
                Text(title)
                    .paradoxText(theme.typography.headline)
                    .foregroundStyle(theme.color.text.primary)
                Text(detail)
                    .paradoxText(theme.typography.bodySmall)
                    .foregroundStyle(theme.color.text.secondary)
            }
        }
    }

    // MARK: - Actions

    private func purchase() async {
        isPurchasing = true
        errorMessage = nil
        defer { isPurchasing = false }
        do {
            try await purchaseService.purchasePriority()
            dismiss()
        } catch PurchaseError.cancelled {
            // User tapped cancel on the App Store sheet — no error shown
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func restore() async {
        isRestoring = true
        errorMessage = nil
        defer { isRestoring = false }
        do {
            try await purchaseService.restorePurchases()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
