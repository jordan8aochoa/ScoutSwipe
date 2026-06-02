import SwiftUI
import ParadoxUI

struct SavedAthletesView: View {
    @Environment(\.paradoxTheme) var theme

    @State private var athletes: [AthleteProfile] = []
    @State private var isLoading = false
    @State private var searchQuery = ""
    @State private var selectedAthlete: AthleteProfile?
    @State private var noteAthlete: AthleteProfile?
    @State private var noteText = ""

    private let feedService = SwipeFeedService.shared
    private let coachService = CoachService.shared
    private let authService = AuthService.shared

    private var filtered: [AthleteProfile] {
        guard !searchQuery.isEmpty else { return athletes }
        let q = searchQuery.lowercased()
        return athletes.filter {
            $0.fullName.lowercased().contains(q) ||
            $0.sport.lowercased().contains(q) ||
            $0.position.lowercased().contains(q) ||
            $0.schoolName.lowercased().contains(q)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            ParadoxNavigationBar(
                title: "Saved Athletes",
                style: .large,
                trailing: {
                    if !athletes.isEmpty {
                        Text("\(athletes.count)")
                            .paradoxText(theme.typography.label)
                            .foregroundStyle(theme.color.text.tertiary)
                    }
                }
            )

            // Search bar
            if !athletes.isEmpty {
                ParadoxSearchBar(text: $searchQuery, placeholder: "Search saved athletes")
                    .padding(.horizontal, theme.spacing.xl)
                    .padding(.bottom, theme.spacing.md)
            }

            if isLoading {
                Spacer()
                ProgressView().tint(theme.color.accent.primary)
                Spacer()
            } else if athletes.isEmpty {
                emptyState
            } else if filtered.isEmpty {
                noResultsState
            } else {
                List {
                    ForEach(filtered) { athlete in
                        HStack(spacing: 0) {
                            SavedAthleteRow(athlete: athlete)
                                .contentShape(Rectangle())
                                .onTapGesture { selectedAthlete = athlete }

                            // Star — top priority toggle
                            Button {
                                togglePriority(athlete: athlete)
                            } label: {
                                Image(systemName: athlete.isTopPriority ? "star.fill" : "star")
                                    .foregroundStyle(athlete.isTopPriority ? Color.yellow : theme.color.text.tertiary)
                                    .font(.system(size: 18))
                                    .frame(width: 40)
                            }
                            .buttonStyle(.plain)

                            // Note
                            Button {
                                noteAthlete = athlete
                                noteText = athlete.note ?? ""
                            } label: {
                                Image(systemName: athlete.note?.isEmpty == false ? "note.text" : "note.text.badge.plus")
                                    .foregroundStyle(athlete.note?.isEmpty == false ? theme.color.accent.primary : theme.color.text.tertiary)
                                    .font(.system(size: 18))
                                    .frame(width: 40)
                            }
                            .buttonStyle(.plain)
                        }
                        .listRowBackground(theme.color.background.primary)
                        .listRowSeparatorTint(theme.color.border.subtle)
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .background(theme.color.background.primary.ignoresSafeArea())
        .sheet(item: $selectedAthlete) { athlete in
            AthleteDetailView(athlete: athlete)
        }
        .sheet(item: $noteAthlete) { athlete in
            ScoutNoteSheet(
                athlete: athlete,
                initialNote: noteText,
                onSave: { note in
                    guard let coachId = coachService.profile?.id else { return }
                    Task { await feedService.updateNote(coachId: coachId, athleteId: athlete.id, note: note) }
                }
            )
        }
        .task {
            await loadSaved()
        }
        .refreshable {
            await loadSaved()
        }
    }

    // MARK: - States

    private var emptyState: some View {
        VStack(spacing: theme.spacing.xl) {
            Spacer()
            Image(systemName: "star.slash")
                .font(.system(size: 64))
                .foregroundStyle(theme.color.text.tertiary)
            Text("No saved athletes yet")
                .paradoxText(theme.typography.titleMedium)
                .foregroundStyle(theme.color.text.primary)
            Text("Swipe right on athletes you're interested in to build your prospect list.")
                .paradoxText(theme.typography.body)
                .foregroundStyle(theme.color.text.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, theme.spacing.xxxl)
            Spacer()
        }
    }

    private var noResultsState: some View {
        VStack(spacing: theme.spacing.md) {
            Spacer()
            Image(systemName: "magnifyingglass")
                .font(.system(size: 44))
                .foregroundStyle(theme.color.text.tertiary)
            Text("No results for \"\(searchQuery)\"")
                .paradoxText(theme.typography.body)
                .foregroundStyle(theme.color.text.secondary)
            Spacer()
        }
    }

    // MARK: - Priority

    private func togglePriority(athlete: AthleteProfile) {
        guard let coachId = coachService.profile?.id,
              let idx = athletes.firstIndex(where: { $0.id == athlete.id }) else { return }
        let newValue = !athletes[idx].isTopPriority
        athletes[idx].isTopPriority = newValue
        // Re-sort: priority athletes float to top
        athletes.sort { $0.isTopPriority && !$1.isTopPriority }
        Task { await feedService.togglePriority(coachId: coachId, athleteId: athlete.id, isPriority: newValue) }
    }

    // MARK: - Load

    private func loadSaved() async {
        guard let coachId = coachService.profile?.id else {
            if let userId = authService.currentUser?.id {
                try? await coachService.fetchProfile(userId: userId)
            }
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            athletes = try await feedService.fetchSavedAthletes(coachId: coachId)
        } catch {
            print("SavedAthletes error:", error)
        }
    }
}

// MARK: - Row

struct SavedAthleteRow: View {
    @Environment(\.paradoxTheme) var theme
    let athlete: AthleteProfile

    var firstVideo: HighlightVideo? { athlete.highlightVideos?.first }

    var body: some View {
        HStack(spacing: theme.spacing.md) {
            // Thumbnail or avatar
            ZStack {
                if let url = firstVideo?.thumbnailURL(width: 120) {
                    AsyncImage(url: url) { image in
                        image.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Rectangle().fill(theme.color.surface.secondary)
                    }
                    .frame(width: 60, height: 60)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: theme.radius.md))
                } else {
                    ParadoxAvatar(
                        url: athlete.profileImageURL.flatMap { URL(string: $0) },
                        fallback: athlete.initials
                    )
                    .controlSize(.large)
                }
            }

            VStack(alignment: .leading, spacing: theme.spacing.xs) {
                Text(athlete.fullName)
                    .paradoxText(theme.typography.headline)
                    .foregroundStyle(theme.color.text.primary)

                HStack(spacing: theme.spacing.sm) {
                    Text(athlete.position)
                        .paradoxText(theme.typography.label)
                        .foregroundStyle(theme.color.accent.primary)
                    Text("•")
                        .foregroundStyle(theme.color.text.tertiary)
                    Text(athlete.sport.capitalized)
                        .paradoxText(theme.typography.bodySmall)
                        .foregroundStyle(theme.color.text.secondary)
                }

                Text("\(athlete.schoolName) • Class of \(athlete.graduationYear)")
                    .paradoxText(theme.typography.caption)
                    .foregroundStyle(theme.color.text.tertiary)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .foregroundStyle(theme.color.text.tertiary)
                .font(.caption)
        }
        .padding(.vertical, theme.spacing.sm)
    }
}
