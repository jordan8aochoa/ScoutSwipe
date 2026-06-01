import SwiftUI
import ParadoxUI

struct ScoutProfileSetupView: View {
    @Environment(\.paradoxTheme) var theme

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var schoolName = ""
    @State private var schoolState = "TX"
    @State private var title = ""
    @State private var isLoading = false
    @State private var errorMessage: String?

    var onComplete: (() -> Void)?

    private let scoutService = ScoutService.shared
    private let authService = AuthService.shared

    private let titleOptions = [
        "Head Coach", "Assistant Coach",
        "Offensive Coordinator", "Defensive Coordinator",
        "Offensive Line Coach", "Defensive Line Coach",
        "Quarterbacks Coach", "Running Backs Coach",
        "Wide Receivers Coach", "Linebackers Coach",
        "Secondary Coach", "Special Teams Coach",
        "Recruiting Coordinator", "Graduate Assistant",
    ]

    private var isValid: Bool {
        !firstName.trimmingCharacters(in: .whitespaces).isEmpty &&
        !lastName.trimmingCharacters(in: .whitespaces).isEmpty &&
        !schoolName.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {
            ParadoxNavigationBar(title: "Scout Profile")

            ScrollView {
                VStack(spacing: theme.spacing.xl) {

                    // Header
                    VStack(spacing: theme.spacing.sm) {
                        ZStack {
                            Circle()
                                .fill(theme.color.accent.primary.opacity(0.12))
                                .frame(width: 72, height: 72)
                            Image(systemName: "binoculars.fill")
                                .font(.system(size: 30))
                                .foregroundStyle(theme.color.accent.primary)
                        }
                        Text("Set up your scout profile")
                            .paradoxText(theme.typography.titleMedium)
                            .foregroundStyle(theme.color.text.primary)
                        Text("This is how athletes and the app identify you.")
                            .paradoxText(theme.typography.bodySmall)
                            .foregroundStyle(theme.color.text.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, theme.spacing.lg)

                    // Form fields
                    VStack(spacing: theme.spacing.lg) {
                        HStack(spacing: theme.spacing.md) {
                            fieldGroup("First Name") {
                                TextField("John", text: $firstName)
                                    .paradoxTextFieldStyle()
                            }
                            fieldGroup("Last Name") {
                                TextField("Smith", text: $lastName)
                                    .paradoxTextFieldStyle()
                            }
                        }

                        fieldGroup("School Name") {
                            TextField("Lincoln High School", text: $schoolName)
                                .paradoxTextFieldStyle()
                        }

                        fieldGroup("State") {
                            Picker("State", selection: $schoolState) {
                                ForEach(USStates.all, id: \.code) { state in
                                    Text(state.name).tag(state.code)
                                }
                            }
                            .pickerStyle(.menu)
                            .padding(theme.spacing.md)
                            .background(theme.color.surface.secondary)
                            .clipShape(RoundedRectangle(cornerRadius: theme.radius.md))
                        }

                        fieldGroup("Title (optional)") {
                            Picker("Title", selection: $title) {
                                Text("Select title").tag("")
                                ForEach(titleOptions, id: \.self) { t in
                                    Text(t).tag(t)
                                }
                            }
                            .pickerStyle(.menu)
                            .padding(theme.spacing.md)
                            .background(theme.color.surface.secondary)
                            .clipShape(RoundedRectangle(cornerRadius: theme.radius.md))
                        }

                        // Sport — read-only, football only
                        fieldGroup("Sport") {
                            HStack {
                                Text("Football")
                                    .paradoxText(theme.typography.body)
                                    .foregroundStyle(theme.color.text.primary)
                                Spacer()
                                Image(systemName: "checkmark")
                                    .foregroundStyle(theme.color.accent.primary)
                                    .font(.caption)
                            }
                            .padding(theme.spacing.md)
                            .background(theme.color.surface.secondary)
                            .clipShape(RoundedRectangle(cornerRadius: theme.radius.md))
                        }
                    }

                    if let msg = errorMessage {
                        Text(msg)
                            .paradoxText(theme.typography.bodySmall)
                            .foregroundStyle(theme.color.status.error)
                    }

                    Button("Start Scouting") { createProfile() }
                        .buttonStyle(.paradoxPrimary)
                        .controlSize(.large)
                        .paradoxLoading(isLoading)
                        .disabled(!isValid || isLoading)

                    Text("Free to use — no credit card required.")
                        .paradoxText(theme.typography.caption)
                        .foregroundStyle(theme.color.text.tertiary)
                        .padding(.bottom, theme.spacing.xl)
                }
                .padding(theme.spacing.xl)
            }
        }
        .background(theme.color.background.primary.ignoresSafeArea())
        .navigationBarHidden(true)
    }

    // MARK: - Helpers

    private func fieldGroup<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: theme.spacing.xs) {
            Text(label)
                .paradoxText(theme.typography.label)
                .foregroundStyle(theme.color.text.secondary)
            content()
        }
    }

    // MARK: - Submit

    private func createProfile() {
        guard let userId = authService.currentUser?.id else { return }
        isLoading = true
        errorMessage = nil

        Task {
            defer { isLoading = false }
            do {
                try await scoutService.createProfile(
                    userId: userId,
                    firstName: firstName.trimmingCharacters(in: .whitespaces),
                    lastName: lastName.trimmingCharacters(in: .whitespaces),
                    schoolName: schoolName.trimmingCharacters(in: .whitespaces),
                    schoolState: schoolState,
                    sport: "football",
                    title: title.isEmpty ? nil : title
                )
                onComplete?()
            } catch {
                errorMessage = "Something went wrong. Please try again."
            }
        }
    }
}
