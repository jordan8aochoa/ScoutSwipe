import SwiftUI
import ParadoxUI

struct SignUpView: View {
    @Environment(\.paradoxTheme) var theme
    @Environment(AppState.self) var appState
    @Environment(\.dismiss) var dismiss

    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var navigateToRole = false
    @State private var ageConfirmed = false
    @State private var termsAccepted = false

    private let authService = AuthService.shared

    private var passwordsMatch: Bool { password == confirmPassword || confirmPassword.isEmpty }
    private var isValid: Bool {
        !email.isEmpty && password.count >= 8 && password == confirmPassword && ageConfirmed && termsAccepted
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: theme.spacing.xl) {
                    // Header
                    VStack(alignment: .leading, spacing: theme.spacing.xs) {
                        Text("Create account")
                            .paradoxText(theme.typography.titleLarge)
                            .foregroundStyle(theme.color.text.primary)
                        Text("Join ScoutSwipe to get discovered")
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
                            SecureField("8+ characters", text: $password)
                                .paradoxTextFieldStyle()
                                .paradoxFieldMessage(
                                    password.isEmpty ? nil :
                                    password.count < 8 ? .error("At least 8 characters required") : nil
                                )
                        }

                        VStack(alignment: .leading, spacing: theme.spacing.xs) {
                            Text("Confirm Password").paradoxText(theme.typography.label)
                                .foregroundStyle(theme.color.text.secondary)
                            SecureField("Repeat password", text: $confirmPassword)
                                .paradoxTextFieldStyle()
                                .paradoxFieldMessage(
                                    !passwordsMatch ? .error("Passwords don't match") : nil
                                )
                        }
                    }

                    // Age gate
                    Button {
                        ageConfirmed.toggle()
                    } label: {
                        HStack(alignment: .top, spacing: theme.spacing.sm) {
                            Image(systemName: ageConfirmed ? "checkmark.square.fill" : "square")
                                .foregroundStyle(ageConfirmed ? theme.color.accent.primary : theme.color.text.tertiary)
                                .font(.title3)
                            Text("I confirm that I am 13 years of age or older.")
                                .paradoxText(theme.typography.bodySmall)
                                .foregroundStyle(theme.color.text.primary)
                                .multilineTextAlignment(.leading)
                            Spacer()
                        }
                    }
                    .buttonStyle(.plain)

                    // Terms agreement
                    Button {
                        termsAccepted.toggle()
                    } label: {
                        HStack(alignment: .top, spacing: theme.spacing.sm) {
                            Image(systemName: termsAccepted ? "checkmark.square.fill" : "square")
                                .foregroundStyle(termsAccepted ? theme.color.accent.primary : theme.color.text.tertiary)
                                .font(.title3)
                            Group {
                                Text("I agree to the ")
                                    .foregroundStyle(theme.color.text.primary)
                                + Text("Terms of Service")
                                    .foregroundStyle(theme.color.accent.primary)
                                + Text(" and ")
                                    .foregroundStyle(theme.color.text.primary)
                                + Text("Privacy Policy")
                                    .foregroundStyle(theme.color.accent.primary)
                                + Text(".")
                                    .foregroundStyle(theme.color.text.primary)
                            }
                            .paradoxText(theme.typography.bodySmall)
                            .multilineTextAlignment(.leading)
                            Spacer()
                        }
                    }
                    .buttonStyle(.plain)

                    // Error
                    if let msg = errorMessage {
                        ParadoxCard {
                            Text(msg)
                                .paradoxText(theme.typography.bodySmall)
                                .foregroundStyle(theme.color.status.error)
                        }
                    }

                    // CTA
                    Button("Create Account") { signUp() }
                        .buttonStyle(.paradoxPrimary)
                        .controlSize(.large)
                        .paradoxLoading(isLoading)
                        .disabled(!isValid || isLoading)

                    // Sign in link
                    HStack(spacing: 4) {
                        Text("Already have an account?")
                            .paradoxText(theme.typography.bodySmall)
                            .foregroundStyle(theme.color.text.tertiary)
                        Button("Sign In") { dismiss() }
                            .buttonStyle(.paradoxLink)
                    }

                    NavigationLink(value: navigateToRole) {
                        EmptyView()
                    }
                }
                .padding(theme.spacing.xl)
            }
            .navigationDestination(isPresented: $navigateToRole) {
                RoleSelectionView()
            }
            .background(theme.color.background.primary.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Back") { dismiss() }.buttonStyle(.paradoxLink)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func signUp() {
        guard isValid else { return }
        isLoading = true
        errorMessage = nil

        Task {
            defer { isLoading = false }
            do {
                try await authService.signUp(email: email, password: password)
                navigateToRole = true
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
