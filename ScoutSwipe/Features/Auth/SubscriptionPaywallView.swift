import SwiftUI
import ParadoxUI

struct SubscriptionPaywallView: View {
    @Environment(\.paradoxTheme) var theme
    @Environment(AppState.self) var appState

    @State private var isPurchasing = false
    @State private var isRestoring = false
    @State private var errorMessage: String?

    private let purchaseService = PurchaseService.shared

    var body: some View {
        VStack(spacing: 0) {
            // Sign out escape hatch — top right
            HStack {
                Spacer()
                Button("Sign Out") {
                    Task { await appState.signOut() }
                }
                .buttonStyle(.paradoxLink)
                .padding(.horizontal, theme.spacing.xl)
                .padding(.top, theme.spacing.xl)
            }

            ScrollView {
                VStack(spacing: theme.spacing.xl) {

                    // Hero
                    VStack(spacing: theme.spacing.md) {
                        Image(systemName: "figure.run.circle.fill")
                            .font(.system(size: 64))
                            .foregroundStyle(theme.color.accent.primary)

                        Text("Start Getting Recruited")
                            .paradoxText(theme.typography.titleLarge)
                            .foregroundStyle(theme.color.text.primary)
                            .multilineTextAlignment(.center)

                        Text("Get your profile and highlights in front of scouts across the country.")
                            .paradoxText(theme.typography.body)
                            .foregroundStyle(theme.color.text.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, theme.spacing.xxxl)
                    }
                    .padding(.top, theme.spacing.lg)

                    // What's included
                    ParadoxCard {
                        VStack(alignment: .leading, spacing: theme.spacing.lg) {
                            Text("What's included")
                                .paradoxText(theme.typography.headline)
                                .foregroundStyle(theme.color.text.primary)

                            featureRow(icon: "person.fill",         text: "Full athlete profile with stats")
                            featureRow(icon: "video.fill",           text: "Upload up to 3 highlight videos")
                            featureRow(icon: "eye.fill",             text: "Visible to scouts nationwide")
                            featureRow(icon: "chart.bar.fill",       text: "See your weekly save & view counts")
                            featureRow(icon: "arrow.uturn.backward", text: "Scouts can undo passes — more exposure")
                        }
                    }
                    .padding(.horizontal, theme.spacing.xl)

                    // Price
                    VStack(spacing: theme.spacing.xs) {
                        Text("$4.99")
                            .font(.system(size: 48, weight: .bold))
                            .foregroundStyle(theme.color.text.primary)
                        Text("per month")
                            .paradoxText(theme.typography.body)
                            .foregroundStyle(theme.color.text.tertiary)
                        Text("Cancel anytime")
                            .paradoxText(theme.typography.caption)
                            .foregroundStyle(theme.color.text.tertiary)
                    }

                    if let error = errorMessage {
                        Text(error)
                            .paradoxText(theme.typography.bodySmall)
                            .foregroundStyle(theme.color.status.error)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, theme.spacing.xl)
                    }

                    // CTAs
                    VStack(spacing: theme.spacing.md) {
                        Button("Subscribe — $4.99/month") {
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

                    Text("Subscription renews automatically at $4.99/month. Cancel anytime in iPhone Settings → Apple ID → Subscriptions.")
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

    private func featureRow(icon: String, text: String) -> some View {
        HStack(spacing: theme.spacing.md) {
            Image(systemName: icon)
                .foregroundStyle(theme.color.accent.primary)
                .frame(width: 22)
            Text(text)
                .paradoxText(theme.typography.body)
                .foregroundStyle(theme.color.text.primary)
            Spacer()
        }
    }

    // MARK: - Actions

    private func purchase() async {
        isPurchasing = true
        errorMessage = nil
        defer { isPurchasing = false }
        do {
            try await purchaseService.purchaseBase()
            appState.completeSubscription()
        } catch PurchaseError.cancelled {
            // User tapped cancel — no error shown
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func restore() async {
        isRestoring = true
        errorMessage = nil
        defer { isRestoring = false }
        do {
            let result = try await purchaseService.restorePurchases()
            if result.hasBase {
                appState.completeSubscription()
            } else {
                errorMessage = "No active subscription found for this Apple ID."
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
