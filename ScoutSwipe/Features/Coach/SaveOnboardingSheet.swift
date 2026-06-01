import SwiftUI
import ParadoxUI

struct SaveOnboardingSheet: View {
    @Environment(\.paradoxTheme) var theme
    @Environment(\.dismiss) var dismiss

    let athlete: AthleteProfile
    var onViewSaved: () -> Void
    var onKeepSwiping: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Handle
            Capsule()
                .fill(theme.color.border.subtle)
                .frame(width: 36, height: 4)
                .padding(.top, theme.spacing.md)
                .padding(.bottom, theme.spacing.xl)

            // Saved confirmation
            ZStack {
                RoundedRectangle(cornerRadius: theme.radius.lg)
                    .fill(
                        LinearGradient(
                            colors: [theme.color.accent.primary.opacity(0.15), theme.color.accent.primary.opacity(0.05)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                HStack(spacing: theme.spacing.md) {
                    Image(systemName: "bookmark.fill")
                        .font(.title2)
                        .foregroundStyle(theme.color.accent.primary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(athlete.firstName) \(athlete.lastName) saved!")
                            .paradoxText(theme.typography.headline)
                            .foregroundStyle(theme.color.text.primary)
                        Text("\(athlete.position) · Class of \(athlete.graduationYear)")
                            .paradoxText(theme.typography.bodySmall)
                            .foregroundStyle(theme.color.text.secondary)
                    }
                    Spacer()
                }
                .padding(theme.spacing.lg)
            }
            .padding(.horizontal, theme.spacing.xl)

            // Explainer heading
            Text("What happens now?")
                .paradoxText(theme.typography.titleMedium)
                .foregroundStyle(theme.color.text.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, theme.spacing.xl)
                .padding(.top, theme.spacing.xl)

            // Three feature rows
            VStack(spacing: theme.spacing.lg) {
                onboardingRow(
                    icon: "star.fill",
                    iconColor: theme.color.accent.primary,
                    title: "Saved to your list",
                    subtitle: "Find them anytime in the Saved tab."
                )
                onboardingRow(
                    icon: "note.text",
                    iconColor: theme.color.status.info,
                    title: "Add private notes",
                    subtitle: "Jot down recruiting thoughts — only visible to you."
                )
                onboardingRow(
                    icon: "lock.shield.fill",
                    iconColor: theme.color.status.success,
                    title: "Athlete sees interest, not you",
                    subtitle: "They see your school and sport, never your name."
                )
            }
            .padding(.horizontal, theme.spacing.xl)
            .padding(.top, theme.spacing.lg)

            Spacer(minLength: theme.spacing.xl)

            // Action buttons
            VStack(spacing: theme.spacing.md) {
                Button("View Saved Athletes") {
                    dismiss()
                    onViewSaved()
                }
                .buttonStyle(.paradoxPrimary)
                .padding(.horizontal, theme.spacing.xl)

                Button("Keep Swiping") {
                    dismiss()
                    onKeepSwiping()
                }
                .buttonStyle(.paradoxGhost)
                .padding(.horizontal, theme.spacing.xl)
            }
            .padding(.bottom, theme.spacing.xxxl)
        }
        .background(theme.color.background.primary)
    }

    private func onboardingRow(icon: String, iconColor: Color, title: String, subtitle: String) -> some View {
        HStack(alignment: .top, spacing: theme.spacing.md) {
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.12))
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundStyle(iconColor)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .paradoxText(theme.typography.body)
                    .foregroundStyle(theme.color.text.primary)
                Text(subtitle)
                    .paradoxText(theme.typography.bodySmall)
                    .foregroundStyle(theme.color.text.secondary)
            }
            Spacer()
        }
    }
}
