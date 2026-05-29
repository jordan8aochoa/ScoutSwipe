import SwiftUI
import ParadoxUI

struct RoleSelectionView: View {
    @Environment(\.paradoxTheme) var theme
    @Environment(AppState.self) var appState

    @State private var selectedRole: UserRole?
    @State private var isLoading = false
    @State private var errorMessage: String?

    private let authService = AuthService.shared

    var body: some View {
        VStack(spacing: 0) {
            ParadoxNavigationBar(title: "Join ScoutSwipe")

            ScrollView {
                VStack(spacing: theme.spacing.xl) {
                    Text("How will you use ScoutSwipe?")
                        .paradoxText(theme.typography.headline)
                        .foregroundStyle(theme.color.text.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.top, theme.spacing.xl)

                    // Athlete Card
                    RoleCard(
                        systemImage: "figure.run",
                        title: "I'm an Athlete",
                        description: "Create your profile, upload your highlight reel, and get discovered by scouts. $4.99/month.",
                        badge: "$4.99/mo",
                        isSelected: selectedRole == .athlete
                    ) {
                        selectedRole = .athlete
                    }

                    // Scout Card
                    RoleCard(
                        systemImage: "binoculars.fill",
                        title: "I'm a Scout",
                        description: "Browse and discover high school athletes. Swipe through highlight reels and build your prospect list. Free.",
                        badge: "Free",
                        isSelected: selectedRole == .scout
                    ) {
                        selectedRole = .scout
                    }

                    if let msg = errorMessage {
                        Text(msg)
                            .paradoxText(theme.typography.bodySmall)
                            .foregroundStyle(theme.color.status.error)
                    }

                    Button("Continue") { confirmRole() }
                        .buttonStyle(.paradoxPrimary)
                        .controlSize(.large)
                        .paradoxLoading(isLoading)
                        .disabled(selectedRole == nil || isLoading)
                }
                .padding(theme.spacing.xl)
            }
        }
        .background(theme.color.background.primary.ignoresSafeArea())
        .navigationBarHidden(true)
    }

    private func confirmRole() {
        guard let role = selectedRole else { return }
        Task { await createUserRecord(role: role) }
    }

    private func createUserRecord(role: UserRole) async {
        isLoading = true
        errorMessage = nil

        do {
            let session = try await SupabaseService.shared.client.auth.session
            try await authService.createUserRecord(
                userId: session.user.id,
                email: session.user.email ?? "",
                role: role
            )
            appState.completeOnboarding()
        } catch {
            errorMessage = error.localizedDescription
            isLoading = false
        }
    }
}

// MARK: - Role Card

private struct RoleCard: View {
    @Environment(\.paradoxTheme) var theme
    let systemImage: String
    let title: String
    let description: String
    let badge: String
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: theme.spacing.lg) {
                ZStack {
                    Circle()
                        .fill(isSelected ? theme.color.accent.primary : theme.color.surface.secondary)
                        .frame(width: 56, height: 56)
                    Image(systemName: systemImage)
                        .font(.title2)
                        .foregroundStyle(isSelected ? theme.color.text.inverse : theme.color.accent.primary)
                }

                VStack(alignment: .leading, spacing: theme.spacing.xs) {
                    HStack {
                        Text(title)
                            .paradoxText(theme.typography.headline)
                            .foregroundStyle(theme.color.text.primary)
                        ParadoxBadge(badge, variant: isSelected ? .accent : .default)
                    }
                    Text(description)
                        .paradoxText(theme.typography.bodySmall)
                        .foregroundStyle(theme.color.text.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? theme.color.accent.primary : theme.color.border.default)
                    .font(.title2)
            }
            .padding(theme.spacing.lg)
            .background(
                RoundedRectangle(cornerRadius: theme.radius.lg)
                    .fill(theme.color.surface.raised)
                    .overlay(
                        RoundedRectangle(cornerRadius: theme.radius.lg)
                            .stroke(
                                isSelected ? theme.color.accent.primary : theme.color.border.subtle,
                                lineWidth: isSelected ? 2 : 1
                            )
                    )
            )
        }
        .buttonStyle(.plain)
        .paradoxAnimation(.spring(response: 0.28, dampingFraction: 0.86), value: isSelected)
    }
}
