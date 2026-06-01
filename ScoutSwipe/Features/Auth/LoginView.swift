import SwiftUI
import ParadoxUI
import LocalAuthentication

struct LoginView: View {
    @Environment(\.paradoxTheme) var theme
    @Environment(AppState.self) var appState
    @Environment(\.dismiss) var dismiss

    @State private var email = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var biometricType: LABiometryType = .none

    private let authService = AuthService.shared

    private var isValid: Bool { !email.isEmpty && !password.isEmpty }

    private var biometricIcon: String {
        biometricType == .faceID ? "faceid" : "touchid"
    }

    private var biometricLabel: String {
        biometricType == .faceID ? "Sign in with Face ID" : "Sign in with Touch ID"
    }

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

                // Biometric sign-in
                if biometricType != .none {
                    Button {
                        signInWithBiometrics()
                    } label: {
                        HStack(spacing: theme.spacing.sm) {
                            Image(systemName: biometricIcon)
                                .font(.title3)
                            Text(biometricLabel)
                                .paradoxText(theme.typography.body)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.paradoxSecondary)
                    .controlSize(.large)
                    .disabled(isLoading)
                }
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
        .onAppear { detectBiometricType() }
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

    private func detectBiometricType() {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else { return }
        biometricType = context.biometryType
    }

    private func signInWithBiometrics() {
        let context = LAContext()
        let reason = biometricType == .faceID
            ? "Use Face ID to sign in to ScoutSwipe"
            : "Use Touch ID to sign in to ScoutSwipe"

        context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { success, error in
            DispatchQueue.main.async {
                guard success else {
                    if let err = error as? LAError, err.code != .userCancel {
                        errorMessage = "Biometric authentication failed. Please sign in with your password."
                    }
                    return
                }
                // Retrieve saved credentials from Keychain
                guard let savedEmail = KeychainHelper.load(key: "scoutswipe.email"),
                      let savedPassword = KeychainHelper.load(key: "scoutswipe.password") else {
                    errorMessage = "No saved credentials found. Please sign in with your password first."
                    return
                }
                isLoading = true
                errorMessage = nil
                Task {
                    defer { isLoading = false }
                    do {
                        try await authService.signIn(email: savedEmail, password: savedPassword)
                    } catch {
                        errorMessage = error.localizedDescription
                    }
                }
            }
        }
    }
}
