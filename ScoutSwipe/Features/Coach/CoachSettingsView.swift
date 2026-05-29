import SwiftUI
import ParadoxUI

struct CoachSettingsView: View {
    @Environment(\.paradoxTheme) var theme
    @Environment(AppState.self) var appState

    @State private var isSigningOut = false

    private let coachService = CoachService.shared

    var body: some View {
        VStack(spacing: 0) {
            ParadoxNavigationBar(title: "Settings", style: .large)

            List {
                // Profile info
                if let profile = coachService.profile {
                    Section {
                        profileInfoRow(label: "Name", value: profile.fullName)
                        profileInfoRow(label: "School", value: "\(profile.schoolName), \(profile.schoolState)")
                        profileInfoRow(label: "Sport", value: profile.sport.capitalized)
                        if let title = profile.title {
                            profileInfoRow(label: "Title", value: title)
                        }
                        HStack {
                            Image(systemName: "checkmark.seal")
                                .foregroundStyle(profile.isVerified ? theme.color.status.success : theme.color.status.warning)
                                .frame(width: 24)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Verification Status")
                                    .paradoxText(theme.typography.caption)
                                    .foregroundStyle(theme.color.text.tertiary)
                                Text(profile.isVerified ? "Verified Coach" : "Pending Verification")
                                    .paradoxText(theme.typography.body)
                                    .foregroundStyle(profile.isVerified ? theme.color.status.success : theme.color.status.warning)
                            }
                        }
                    } header: {
                        Text("Coach Profile")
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

                // Sign out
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
                } header: {
                    Text("Account Actions")
                        .paradoxText(theme.typography.label)
                        .foregroundStyle(theme.color.text.secondary)
                }
                .listRowBackground(theme.color.surface.raised)
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(theme.color.background.primary)
        }
        .background(theme.color.background.primary.ignoresSafeArea())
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
