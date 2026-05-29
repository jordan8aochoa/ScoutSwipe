import SwiftUI
import ParadoxUI

struct AthleteSettingsView: View {
    @Environment(\.paradoxTheme) var theme
    @Environment(AppState.self) var appState

    @State private var showDeleteConfirm = false
    @State private var isSigningOut = false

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
                                set: { _ in Task { try? await athleteService.setPublished(!p.isPublished) } }
                            ))
                        }
                    }
                } header: {
                    Text("Profile")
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
