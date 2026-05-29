import SwiftUI
import ParadoxUI

struct AuthRootView: View {
    @Environment(\.paradoxTheme) var theme
    @State private var showSignUp = false

    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: [
                    theme.color.background.primary,
                    theme.color.accent.primarySubtle.opacity(0.3),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                // Logo
                VStack(spacing: theme.spacing.md) {
                    Image(systemName: "figure.run.circle.fill")
                        .font(.system(size: 80))
                        .foregroundStyle(theme.color.accent.primary)

                    Text("ScoutSwipe")
                        .paradoxText(theme.typography.display)
                        .foregroundStyle(theme.color.text.primary)

                    Text("Where coaches discover tomorrow's stars")
                        .paradoxText(theme.typography.body)
                        .foregroundStyle(theme.color.text.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, theme.spacing.xxxl)

                Spacer()

                // CTAs
                VStack(spacing: theme.spacing.md) {
                    NavigationLink(destination: SignUpView()) {
                        Text("Create Account")
                    }
                    .buttonStyle(.paradoxPrimary)
                    .controlSize(.large)

                    NavigationLink(destination: LoginView()) {
                        Text("Sign In")
                    }
                    .buttonStyle(.paradoxSecondary)
                    .controlSize(.large)
                }
                .padding(.horizontal, theme.spacing.xl)
                .padding(.bottom, theme.spacing.xxxl)
            }
        }
        .navigationBarHidden(true)
    }
}
