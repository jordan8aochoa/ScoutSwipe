import SwiftUI
import ParadoxUI

struct VerificationPendingView: View {
    @Environment(\.paradoxTheme) var theme
    @Environment(AppState.self) var appState

    private let coachService = CoachService.shared

    var body: some View {
        VStack(spacing: theme.spacing.xxxl) {
            Spacer()

            VStack(spacing: theme.spacing.xl) {
                ZStack {
                    Circle()
                        .fill(theme.color.status.warning.opacity(0.15))
                        .frame(width: 100, height: 100)
                    Image(systemName: "clock.badge.checkmark")
                        .font(.system(size: 48))
                        .foregroundStyle(theme.color.status.warning)
                }

                VStack(spacing: theme.spacing.md) {
                    Text("Verification Pending")
                        .paradoxText(theme.typography.titleMedium)
                        .foregroundStyle(theme.color.text.primary)

                    Text("We're verifying your coaching credentials. This usually takes 1-2 business days.")
                        .paradoxText(theme.typography.body)
                        .foregroundStyle(theme.color.text.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, theme.spacing.xl)
                }

                ParadoxCard {
                    VStack(alignment: .leading, spacing: theme.spacing.md) {
                        verificationStep(
                            icon: "envelope.badge",
                            title: "Email submitted",
                            done: true
                        )
                        Divider()
                        verificationStep(
                            icon: "person.badge.shield.checkmark",
                            title: "Identity verification",
                            done: false
                        )
                        Divider()
                        verificationStep(
                            icon: "checkmark.seal",
                            title: "Account activated",
                            done: false
                        )
                    }
                }
                .padding(.horizontal, theme.spacing.xl)
            }

            Spacer()

            VStack(spacing: theme.spacing.md) {
                Button("Check Status") {
                    Task { await coachService.triggerVerification() }
                }
                .buttonStyle(.paradoxSecondary)
                .controlSize(.large)

                Button("Sign Out") {
                    Task { await appState.signOut() }
                }
                .buttonStyle(.paradoxTertiary)
            }
            .padding(.horizontal, theme.spacing.xl)
            .padding(.bottom, theme.spacing.xxxl)
        }
        .background(theme.color.background.primary.ignoresSafeArea())
    }

    private func verificationStep(icon: String, title: String, done: Bool) -> some View {
        HStack(spacing: theme.spacing.md) {
            Image(systemName: done ? "checkmark.circle.fill" : icon)
                .foregroundStyle(done ? theme.color.status.success : theme.color.text.tertiary)
                .font(.title3)

            Text(title)
                .paradoxText(theme.typography.body)
                .foregroundStyle(done ? theme.color.text.primary : theme.color.text.secondary)

            Spacer()

            if done {
                ParadoxBadge("Done", variant: .success)
            }
        }
    }
}
