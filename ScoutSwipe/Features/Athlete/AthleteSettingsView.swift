import SwiftUI
import ParadoxUI

struct AthleteSettingsView: View {
    @Environment(\.paradoxTheme) var theme
    @Environment(AppState.self) var appState

    @State private var showDeleteConfirm = false
    @State private var isSigningOut = false
    @State private var isDeletingAccount = false
    @State private var showPriorityUpgrade = false
    @State private var deleteAccountError: String?

    private let athleteService = AthleteService.shared
    private var profile: AthleteProfile? { athleteService.profile }

    var body: some View {
        VStack(spacing: 0) {
            ParadoxNavigationBar(title: "Settings", style: .large)

            List {
                // Profile section
                Section {
                    settingRow(icon: "person.fill", label: "Edit Profile", action: {})
                    settingRow(icon: "video.fill", label: "Manage Videos", action: {})
                    if let p = profile {
                        HStack {
                            Image(systemName: "eye")
                                .foregroundStyle(theme.color.text.secondary)
                                .frame(width: 24)
                            Text("Profile Visibility")
                                .paradoxText(theme.typography.body)
                                .foregroundStyle(theme.color.text.primary)
                            Spacer()
                            ParadoxToggle(isOn: Binding(
                                get: { p.isPublished },
                                set: { _ in
                                    guard p.highlightVideos?.isEmpty == false else { return }
                                    Task { try? await athleteService.setPublished(!p.isPublished) }
                                }
                            ))
                        }
                    }
                } header: {
                    Text("Profile")
                        .paradoxText(theme.typography.label)
                        .foregroundStyle(theme.color.text.secondary)
                }
                .listRowBackground(theme.color.surface.raised)

                // Subscription section
                Section {
                    // Priority plan — add-on
                    let isPriority = profile?.isPriority ?? false
                    Button {
                        if !isPriority { showPriorityUpgrade = true }
                    } label: {
                        HStack {
                            Image(systemName: "bolt.fill")
                                .foregroundStyle(isPriority ? theme.color.accent.primary : theme.color.text.secondary)
                                .frame(width: 24)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Priority Plan")
                                    .paradoxText(theme.typography.body)
                                    .foregroundStyle(theme.color.text.primary)
                                Text(isPriority ? "$4.99/month · Active — You appear first in the feed" : "Add $4.99/month · Appear first in every scout's feed")
                                    .paradoxText(theme.typography.caption)
                                    .foregroundStyle(isPriority ? theme.color.accent.primary : theme.color.text.tertiary)
                            }
                            Spacer()
                            if !isPriority {
                                Text("Upgrade")
                                    .paradoxText(theme.typography.label)
                                    .foregroundStyle(theme.color.accent.primary)
                            } else {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(theme.color.accent.primary)
                                    .font(.caption)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                } header: {
                    Text("Subscription")
                        .paradoxText(theme.typography.label)
                        .foregroundStyle(theme.color.text.secondary)
                }
                .listRowBackground(theme.color.surface.raised)

                // Account section
                Section {
                    if let user = AuthService.shared.currentUser {
                        HStack {
                            Image(systemName: "envelope")
                                .foregroundStyle(theme.color.text.secondary)
                                .frame(width: 24)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Email")
                                    .paradoxText(theme.typography.caption)
                                    .foregroundStyle(theme.color.text.tertiary)
                                Text(user.email)
                                    .paradoxText(theme.typography.body)
                                    .foregroundStyle(theme.color.text.primary)
                            }
                        }
                    }
                } header: {
                    Text("Account")
                        .paradoxText(theme.typography.label)
                        .foregroundStyle(theme.color.text.secondary)
                }
                .listRowBackground(theme.color.surface.raised)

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

                // Danger zone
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
                            if isSigningOut {
                                ProgressView().tint(theme.color.status.error)
                            }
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
                            if isDeletingAccount {
                                ProgressView().tint(theme.color.status.error)
                            }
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
                    Text("Deleting your account is permanent and cannot be undone. All profile data and videos will be removed.")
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
        .sheet(isPresented: $showPriorityUpgrade) {
            PriorityUpgradeView()
        }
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
            Text("This permanently deletes your profile, highlight videos, and all data. This cannot be undone.")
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

    private func settingRow(icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(theme.color.text.secondary)
                    .frame(width: 24)
                Text(label)
                    .paradoxText(theme.typography.body)
                    .foregroundStyle(theme.color.text.primary)
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(theme.color.text.tertiary)
                    .font(.caption)
            }
        }
        .buttonStyle(.plain)
    }
}
