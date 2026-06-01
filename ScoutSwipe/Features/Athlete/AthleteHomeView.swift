import SwiftUI
import ParadoxUI

struct AthleteHomeView: View {
    @Environment(\.paradoxTheme) var theme
    @Environment(AppState.self) var appState

    @State private var showVideoUpload = false
    @State private var showProfileSetup = false
    @State private var showPriorityUpsell = false
    @State private var isPublishing = false
    @State private var isReordering = false

    private let athleteService = AthleteService.shared
    private let authService = AuthService.shared

    var profile: AthleteProfile? { athleteService.profile }
    var videos: [HighlightVideo] { profile?.highlightVideos ?? [] }
    var completeness: Int { profile?.completenessScore ?? 0 }

    var body: some View {
        VStack(spacing: 0) {
            ParadoxNavigationBar(
                title: "My Profile",
                trailing: {
                    if let p = profile {
                        Button(p.isPublished ? "Published" : "Hidden") {
                            togglePublish()
                        }
                        .buttonStyle(p.isPublished ? .paradoxPrimary : .paradoxGhost)
                        .controlSize(.small)
                        .paradoxLoading(isPublishing)
                    }
                }
            )

            if athleteService.isLoading {
                loadingState
            } else if let p = profile {
                ScrollView {
                    VStack(spacing: theme.spacing.xl) {
                        // Profile photo
                        if let userId = authService.currentUser?.id {
                            HStack {
                                Spacer()
                                VStack(spacing: theme.spacing.xs) {
                                    ProfilePhotoPicker(userId: userId, currentURL: p.profileImageURL)
                                    Text("Profile Photo")
                                        .paradoxText(theme.typography.caption)
                                        .foregroundStyle(theme.color.text.tertiary)
                                }
                                Spacer()
                            }
                        }

                        // Card preview (how coaches see you)
                        SwipeCardView(athlete: p, isPreview: true)
                            .padding(.horizontal, theme.spacing.lg)

                        // Completeness
                        completenessSection(score: completeness)

                        // Videos
                        videosSection(videos: videos, athleteId: p.id)

                        // Publish CTA
                        if !p.isPublished {
                            publishCTA(canPublish: completeness >= 60)
                        }
                    }
                    .padding(.bottom, 100) // tab bar clearance
                }
            } else {
                emptyState
            }
        }
        .background(theme.color.background.primary.ignoresSafeArea())
        .sheet(isPresented: $showVideoUpload) {
            if let id = profile?.id {
                let isFirstVideo = videos.isEmpty
                VideoUploadView(
                    athleteId: id,
                    sortOrder: (videos.count + 1),
                    onComplete: { _ in
                        Task {
                            try? await athleteService.fetchProfile(userId: authService.currentUser!.id)
                            if isFirstVideo, let p = athleteService.profile, !p.isPriority {
                                showPriorityUpsell = true
                            }
                        }
                    }
                )
            }
        }
        .sheet(isPresented: $showPriorityUpsell) {
            PriorityUpgradeView()
        }
        .sheet(isPresented: $showProfileSetup) {
            ProfileSetupView()
        }
        .task {
            if let userId = authService.currentUser?.id {
                try? await athleteService.fetchProfile(userId: userId)
            }
        }
    }

    // MARK: - Sub Views

    private var loadingState: some View {
        VStack {
            Spacer()
            ProgressView().tint(theme.color.accent.primary)
            Spacer()
        }
    }

    private var emptyState: some View {
        VStack(spacing: theme.spacing.xl) {
            Spacer()
            Image(systemName: "person.badge.plus")
                .font(.system(size: 64))
                .foregroundStyle(theme.color.accent.primary)
            Text("Build your profile")
                .paradoxText(theme.typography.titleMedium)
                .foregroundStyle(theme.color.text.primary)
            Text("Create your athlete profile so scouts can discover you.")
                .paradoxText(theme.typography.body)
                .foregroundStyle(theme.color.text.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, theme.spacing.xxxl)
            Button("Get Started") { showProfileSetup = true }
                .buttonStyle(.paradoxPrimary)
                .controlSize(.large)
            Spacer()
        }
    }

    private func completenessSection(score: Int) -> some View {
        VStack(alignment: .leading, spacing: theme.spacing.sm) {
            HStack {
                Text("Profile Completeness")
                    .paradoxText(theme.typography.headline)
                    .foregroundStyle(theme.color.text.primary)
                Spacer()
                Text("\(score)%")
                    .paradoxText(theme.typography.headline)
                    .foregroundStyle(theme.color.accent.primary)
            }
            .padding(.horizontal, theme.spacing.xl)

            ProgressView(value: Double(score), total: 100)
                .tint(score >= 80 ? theme.color.status.success : theme.color.accent.primary)
                .padding(.horizontal, theme.spacing.xl)

            if score < 100 {
                Text(completenessHint(score: score))
                    .paradoxText(theme.typography.bodySmall)
                    .foregroundStyle(theme.color.text.tertiary)
                    .padding(.horizontal, theme.spacing.xl)
            }
        }
    }

    private func videosSection(videos: [HighlightVideo], athleteId: UUID) -> some View {
        VStack(alignment: .leading, spacing: theme.spacing.md) {
            HStack {
                Text("Highlight Videos")
                    .paradoxText(theme.typography.headline)
                    .foregroundStyle(theme.color.text.primary)
                Spacer()
                if videos.count > 1 {
                    Button(isReordering ? "Done" : "Reorder") {
                        isReordering.toggle()
                    }
                    .buttonStyle(.paradoxGhost)
                    .controlSize(.small)
                }
                if videos.count < 3 && !isReordering {
                    Button("Add Video") { showVideoUpload = true }
                        .buttonStyle(.paradoxSecondary)
                        .controlSize(.small)
                }
            }
            .padding(.horizontal, theme.spacing.xl)

            if videos.isEmpty {
                ParadoxCard {
                    VStack(spacing: theme.spacing.md) {
                        Image(systemName: "video.slash")
                            .font(.title)
                            .foregroundStyle(theme.color.text.tertiary)
                        Text("No highlight videos yet")
                            .paradoxText(theme.typography.body)
                            .foregroundStyle(theme.color.text.secondary)
                        Text("Athletes with videos get 3× more views")
                            .paradoxText(theme.typography.bodySmall)
                            .foregroundStyle(theme.color.text.tertiary)
                        Button("Add Your First Video") { showVideoUpload = true }
                            .buttonStyle(.paradoxPrimary)
                    }
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, theme.spacing.xl)
            } else if isReordering {
                // Drag-to-reorder list
                List {
                    ForEach(videos) { video in
                        VideoRowView(video: video)
                            .listRowBackground(theme.color.background.primary)
                            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                    }
                    .onMove { from, to in
                        Task { try? await athleteService.reorderVideos(videos: videos, from: from, to: to) }
                    }
                }
                .listStyle(.plain)
                .environment(\.editMode, .constant(.active))
                .frame(height: CGFloat(videos.count) * 80)
            } else {
                ForEach(videos) { video in
                    VideoRowView(video: video)
                        .padding(.horizontal, theme.spacing.xl)
                }
            }
        }
    }

    private func publishCTA(canPublish: Bool) -> some View {
        ParadoxCard {
            VStack(spacing: theme.spacing.md) {
                Image(systemName: canPublish ? "eye" : "eye.slash")
                    .font(.title2)
                    .foregroundStyle(canPublish ? theme.color.accent.primary : theme.color.text.tertiary)
                Text(canPublish ? "Ready to be discovered!" : "Complete your profile first")
                    .paradoxText(theme.typography.headline)
                    .foregroundStyle(theme.color.text.primary)
                Text(canPublish
                    ? "Publish your profile so scouts can find you in the swipe feed."
                    : "A highlight video is required to be discovered by scouts."
                )
                .paradoxText(theme.typography.bodySmall)
                .foregroundStyle(theme.color.text.secondary)
                .multilineTextAlignment(.center)

                if canPublish {
                    Button("Publish Profile") { togglePublish() }
                        .buttonStyle(.paradoxPrimary)
                        .paradoxLoading(isPublishing)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, theme.spacing.xl)
    }

    // MARK: - Actions

    private func togglePublish() {
        guard let p = profile else { return }
        // Prevent publishing without a highlight video
        if !p.isPublished && (p.highlightVideos?.isEmpty != false) {
            // Can't publish without video — the UI already shows the CTA, nothing to do
            return
        }
        isPublishing = true
        Task {
            defer { isPublishing = false }
            try? await athleteService.setPublished(!p.isPublished)
        }
    }

    private func completenessHint(score: Int) -> String {
        if score < 40 { return "Add your school, height, and weight to get started." }
        if score < 60 { return "Add a highlight video to unlock publishing." }
        if score < 80 { return "Add a bio to boost your visibility." }
        return "Add a profile photo to reach 100%."
    }
}

// MARK: - Video Row

struct VideoRowView: View {
    @Environment(\.paradoxTheme) var theme
    let video: HighlightVideo

    @State private var showPreviewPicker = false
    @State private var showDeleteConfirm = false
    @State private var previewStart: Double

    private let athleteService = AthleteService.shared

    init(video: HighlightVideo) {
        self.video = video
        _previewStart = State(initialValue: Double(video.previewStartSeconds))
    }

    var previewStartDisplay: String {
        let s = Int(previewStart)
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    var body: some View {
        ParadoxCard {
            VStack(alignment: .leading, spacing: theme.spacing.sm) {
                HStack(spacing: theme.spacing.md) {
                    AsyncImage(url: video.thumbnailURL(width: 120)) { image in
                        image.resizable().aspectRatio(16/9, contentMode: .fill)
                    } placeholder: {
                        Rectangle().fill(theme.color.surface.secondary)
                    }
                    .frame(width: 80, height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: theme.radius.sm))

                    VStack(alignment: .leading, spacing: theme.spacing.xxs) {
                        Text(video.title ?? "Highlight \(video.sortOrder)")
                            .paradoxText(theme.typography.label)
                            .foregroundStyle(theme.color.text.primary)
                        if let dur = video.durationDisplay {
                            Text(dur)
                                .paradoxText(theme.typography.caption)
                                .foregroundStyle(theme.color.text.tertiary)
                        }
                    }
                    Spacer()
                    Button {
                        showPreviewPicker.toggle()
                    } label: {
                        Image(systemName: "scissors")
                            .foregroundStyle(theme.color.accent.primary)
                    }
                    Button {
                        showDeleteConfirm = true
                    } label: {
                        Image(systemName: "trash")
                            .foregroundStyle(theme.color.status.error)
                    }
                }

                // Preview start picker (expandable)
                if showPreviewPicker {
                    VStack(alignment: .leading, spacing: theme.spacing.xs) {
                        HStack {
                            Image(systemName: "play.rectangle")
                                .font(.caption)
                                .foregroundStyle(theme.color.accent.primary)
                            Text("Scout preview starts at \(previewStartDisplay)")
                                .paradoxText(theme.typography.caption)
                                .foregroundStyle(theme.color.text.secondary)
                            Spacer()
                            Text("60s clip")
                                .paradoxText(theme.typography.caption)
                                .foregroundStyle(theme.color.text.tertiary)
                        }

                        let maxStart = max(0.0, Double(video.durationSeconds ?? 600) - 60.0)
                        Slider(value: $previewStart, in: 0...maxStart, step: 1)
                            .tint(theme.color.accent.primary)
                            .onChange(of: previewStart) { _, newVal in
                                Task { try? await athleteService.setPreviewStart(videoId: video.id, seconds: Int(newVal)) }
                            }

                        Text("Drag to choose which 60 seconds scouts see when swiping")
                            .paradoxText(theme.typography.caption)
                            .foregroundStyle(theme.color.text.tertiary)
                    }
                    .padding(.top, theme.spacing.xs)
                }
            }
        }
        .paradoxCardPadding(.compact)
        .confirmationDialog("Delete this video?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                Task { try? await athleteService.deleteVideo(videoId: video.id) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This cannot be undone. To replace it, delete and upload a new video.")
        }
    }
}
