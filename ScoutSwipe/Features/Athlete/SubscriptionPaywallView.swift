import SwiftUI
import StoreKit
import ParadoxUI

struct SubscriptionPaywallView: View {
    @Environment(\.paradoxTheme) var theme
    @Environment(AppState.self) var appState
    @Environment(\.dismiss) var dismiss

    @State private var isLoading = false
    @State private var errorMessage: String?

    private let subscriptionService = SubscriptionService.shared

    var body: some View {
        VStack(spacing: 0) {
            // Header
            ZStack(alignment: .bottom) {
                LinearGradient(
                    colors: [theme.color.accent.primary, theme.color.accent.primarySubtle],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .frame(height: 280)

                VStack(spacing: theme.spacing.md) {
                    Image(systemName: "figure.run.circle.fill")
                        .font(.system(size: 72))
                        .foregroundStyle(.white)

                    Text("Get Discovered")
                        .font(.system(size: 32, weight: .black))
                        .foregroundStyle(.white)

                    Text("Put your highlight reel in front of\nscouts across the country.")
                        .font(.system(size: 16))
                        .foregroundStyle(.white.opacity(0.9))
                        .multilineTextAlignment(.center)
                }
                .padding(.bottom, theme.spacing.xxxl)
            }

            ScrollView {
                VStack(spacing: theme.spacing.xl) {

                    // Features list
                    VStack(alignment: .leading, spacing: theme.spacing.lg) {
                        featureRow(icon: "play.rectangle.fill",    text: "Upload your highlight reel video")
                        featureRow(icon: "person.crop.rectangle",  text: "Full athlete profile visible to scouts")
                        featureRow(icon: "chart.bar.fill",         text: "See how many scouts viewed your profile")
                        featureRow(icon: "star.fill",              text: "Get saved to scout prospect lists")
                        featureRow(icon: "arrow.up.circle.fill",   text: "Ranked higher in scout feeds")
                    }
                    .padding(theme.spacing.xl)
                    .background(theme.color.surface.raised)
                    .clipShape(RoundedRectangle(cornerRadius: theme.radius.xl))

                    // Price card
                    VStack(spacing: theme.spacing.md) {
                        if let product = subscriptionService.monthlyProduct {
                            Text(product.displayPrice)
                                .font(.system(size: 42, weight: .black))
                                .foregroundStyle(theme.color.text.primary)
                            Text("per month · cancel anytime")
                                .paradoxText(theme.typography.bodySmall)
                                .foregroundStyle(theme.color.text.tertiary)
                        } else {
                            Text("$4.99")
                                .font(.system(size: 42, weight: .black))
                                .foregroundStyle(theme.color.text.primary)
                            Text("per month · cancel anytime")
                                .paradoxText(theme.typography.bodySmall)
                                .foregroundStyle(theme.color.text.tertiary)
                        }
                    }

                    if let msg = errorMessage {
                        Text(msg)
                            .paradoxText(theme.typography.bodySmall)
                            .foregroundStyle(theme.color.status.error)
                            .multilineTextAlignment(.center)
                    }

                    // Subscribe button
                    Button(action: subscribe) {
                        Text("Start Athlete Profile — $4.99/mo")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(theme.color.accent.primary)
                            .clipShape(RoundedRectangle(cornerRadius: theme.radius.lg))
                    }
                    .paradoxLoading(isLoading)
                    .disabled(isLoading)

                    // Restore button
                    Button("Restore Purchases") { restore() }
                        .buttonStyle(.paradoxLink)
                        .controlSize(.small)

                    Text("Subscription auto-renews monthly. Cancel anytime in Settings → Subscriptions.")
                        .paradoxText(theme.typography.caption)
                        .foregroundStyle(theme.color.text.tertiary)
                        .multilineTextAlignment(.center)
                }
                .padding(theme.spacing.xl)
            }
        }
        .background(theme.color.background.primary.ignoresSafeArea())
        .navigationBarHidden(true)
        .task {
            await subscriptionService.loadProducts()
            await subscriptionService.checkCurrentEntitlements()
            // If they already have an active sub (e.g. restored), dismiss
            if appState.athleteHasSubscription { dismiss() }
        }
    }

    // MARK: - Actions

    private func subscribe() {
        isLoading = true
        errorMessage = nil
        Task {
            defer { isLoading = false }
            do {
                try await subscriptionService.purchase()
                await appState.refreshUser()
                dismiss()
            } catch SubscriptionError.cancelled {
                // No error message — user chose to cancel
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func restore() {
        isLoading = true
        errorMessage = nil
        Task {
            defer { isLoading = false }
            do {
                try await subscriptionService.restorePurchases()
                await appState.refreshUser()
                if appState.athleteHasSubscription { dismiss() }
                else { errorMessage = "No active subscription found." }
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    // MARK: - Feature Row

    private func featureRow(icon: String, text: String) -> some View {
        HStack(spacing: theme.spacing.md) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(theme.color.accent.primary)
                .frame(width: 28)
            Text(text)
                .paradoxText(theme.typography.body)
                .foregroundStyle(theme.color.text.primary)
            Spacer()
        }
    }
}
