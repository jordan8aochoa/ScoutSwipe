import SwiftUI
import ParadoxUI

struct LoginView: View {
    @Environment(\.paradoxTheme) var theme
    @Environment(AppState.self) var appState
    @Environment(\.dismiss) var dismiss

    @State private var email = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var errorMessage: String?

    private let authService = AuthService.shared

    private var isValid: Bool { !email.isEmpty && !password.isEmpty }

    var body: some View {
        ScrollView {
            VStack(spacing: theme.spacing.xl) {
                // Header
                VStack(alignment: .leading, spacing: theme.spacing.xs) {
                    Text("Welcome back")
                        .paradoxText(theme.typography.titleLarge)
                        .foregroundStyle(theme.color.text.primary)
                    Text("Sign in to your account")
                        .paradoxText(theme.typography.body)
                        .foregroundStyle(theme.color.text.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                // Fields
                VStack(spacing: theme.spacing.lg) {
                    VStack(alignment: .leading, spacing: theme.spacing.xs) {
                        Text("Email").paradoxText(theme.typography.label)
                            .foregroundStyle(theme.color.text.secondary)
                        TextField("you@school.edu", text: $email)
                            .paradoxTextFieldStyle()
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }

                    VStack(alignment: .leading, spacing: theme.spacing.xs) {
                        Text("Password").paradoxText(theme.typography.label)
                            .foregroundStyle(theme.color.text.secondary)
                        SecureField("Your password", text: $password)
                            .paradoxTextFieldStyle()
                    }
                }

                // Error
                if let msg = errorMessage {
                    ParadoxCard {
                        Text(msg)
                            .paradoxText(theme.typography.bodySmall)
                            .foregroundStyle(theme.color.status.error)
                    }
                }

                // Sign In
                Button("Sign In") { signIn() }
                    .buttonStyle(.paradoxPrimary)
                    .controlSize(.large)
                    .paradoxLoading(isLoading)
                    .disabled(!isValid || isLoading)
            }
            .padding(theme.spacing.xl)
        }
        .background(theme.color.background.primary.ignoresSafeArea())
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Back") { dismiss() }.buttonStyle(.paradoxLink)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private func signIn() {
        guard isValid else { return }
        isLoading = true
        errorMessage = nil

        Task {
            defer { isLoading = false }
            do {
                try await authService.signIn(email: email, password: password)
                // AppState.authStatus updated via authService.currentUser observer
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
