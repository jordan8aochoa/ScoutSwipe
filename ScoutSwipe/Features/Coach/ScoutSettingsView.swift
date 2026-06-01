import SwiftUI
import ParadoxUI

struct ScoutSettingsView: View {
    @Environment(\.paradoxTheme) var theme
    @Environment(AppState.self) var appState

    @State private var isSigningOut = false
    @State private var isDeletingAccount = false
    @State private var showDeleteConfirm = false
    @State private var deleteAccountError: String?

    private let scoutService = ScoutService.shared

    var body: some View {
        VStack(spacing: 0) {
            ParadoxNavigationBar(title: "Settings", style: .large)

            List {
                // Profile info
                if let profile = scoutService.profile {
                    Section {
                        profileInfoRow(label: "Name", value: profile.fullName)
                        profileInfoRow(label: "School", value: "\(profile.schoolName), \(profile.schoolState)")
                        profileInfoRow(label: "Sport", value: profile.sport.capitalized)
                        if let title = profile.title {
                            profileInfoRow(label: "Title", value: title)
                        }
                    } header: {
                        Text("Scout Profile")
                            .paradoxText(theme.typography.label)
                            .foregroundStyle(theme.color.text.secondary)
                    }
                    .listRowBackground(theme.color.surface.raised)
                }

                // Account
                if let user = AuthService.shared.currentUser {
                    Section {
                        profileInfoRow(label: "Email", value: user.email)
                    } header: {
                        Text("Account")
                            .paradoxText(theme.typography.label)
                            .foregroundStyle(theme.color.text.secondary)
                    }
                    .listRowBackground(theme.color.surface.raised)
                }

                // Legal
                Section {
                    if let privacyURL = URL(string: "https://app.termly.io/policy-viewer/policy.html?policyUUID=33d58aa4-70c0-4063-b2de-2d3d5d6b929a") {
                        Link(destination: privacyURL) {
                            HStack {
                                Image(systemName: "hand.raised.fill")
                                    .foregroundStyle(theme.color.text.secondary)
                                    .frame(width: 24)
                                Text("Privacy Policy")
                                    .paradoxText(theme.typography.body)
                                    .foregroundStyle(theme.color.text.primary)
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .foregroundStyle(theme.color.text.tertiary)
                                    .font(.caption)
                            }
                        }
                    }
                    if let termsURL = URL(string: "https://gist.github.com/zach8a/6b5834e22fe0d724128c0302df2d1039") {
                        Link(destination: termsURL) {
                            HStack {
                                Image(systemName: "doc.text.fill")
                                    .foregroundStyle(theme.color.text.secondary)
                                    .frame(width: 24)
                                Text("Terms of Service")
                                    .paradoxText(theme.typography.body)
                                    .foregroundStyle(theme.color.text.primary)
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .foregroundStyle(theme.color.text.tertiary)
                                    .font(.caption)
                            }
                        }
                    }
                } header: {
                    Text("Legal")
                        .paradoxText(theme.typography.label)
                        .foregroundStyle(theme.color.text.secondary)
                }
                .listRowBackground(theme.color.surface.raised)

                // Sign out + Delete
                Section {
                    Button {
                        isSigningOut = true
                        Task {
                            await appState.signOut()
                            isSigningOut = false
                        }
                    } label: {
                        HStack {
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                                .foregroundStyle(theme.color.status.error)
                                .frame(width: 24)
                            Text("Sign Out")
                                .paradoxText(theme.typography.body)
                                .foregroundStyle(theme.color.status.error)
                            Spacer()
                            if isSigningOut { ProgressView().tint(theme.color.status.error) }
                        }
                    }
                    .buttonStyle(.plain)

                    Button {
                        showDeleteConfirm = true
                    } label: {
                        HStack {
                            Image(systemName: "trash.fill")
                                .foregroundStyle(theme.color.status.error)
                                .frame(width: 24)
                            Text("Delete Account")
                                .paradoxText(theme.typography.body)
                                .foregroundStyle(theme.color.status.error)
                            Spacer()
                            if isDeletingAccount { ProgressView().tint(theme.color.status.error) }
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(isDeletingAccount)

                    if let err = deleteAccountError {
                        Text(err)
                            .paradoxText(theme.typography.caption)
                            .foregroundStyle(theme.color.status.error)
                    }
                } header: {
                    Text("Account Actions")
                        .paradoxText(theme.typography.label)
                        .foregroundStyle(theme.color.text.secondary)
                } footer: {
                    Text("Deleting your account is permanent and cannot be undone.")
                        .paradoxText(theme.typography.caption)
                        .foregroundStyle(theme.color.text.tertiary)
                }
                .listRowBackground(theme.color.surface.raised)
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(theme.color.background.primary)
        }
        .background(theme.color.background.primary.ignoresSafeArea())
        .confirmationDialog(
            "Delete your account?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Delete Account", role: .destructive) {
                Task { await deleteAccount() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently deletes your scout profile and all saved athletes. This cannot be undone.")
        }
        .task {
            if let userId = AuthService.shared.currentUser?.id {
                try? await scoutService.fetchProfile(userId: userId)
            }
        }
    }

    private func deleteAccount() async {
        isDeletingAccount = true
        deleteAccountError = nil
        defer { isDeletingAccount = false }
        do {
            try await AuthService.shared.deleteAccount()
            await appState.signOut()
        } catch {
            deleteAccountError = "Failed to delete account. Please try again."
        }
    }

    private func profileInfoRow(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .paradoxText(theme.typography.caption)
                .foregroundStyle(theme.color.text.tertiary)
            Text(value)
                .paradoxText(theme.typography.body)
                .foregroundStyle(theme.color.text.primary)
        }
    }
}
