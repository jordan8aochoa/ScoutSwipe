import SwiftUI
import ParadoxUI

struct AthleteDetailView: View {
    @Environment(\.paradoxTheme) var theme
    @Environment(\.dismiss) var dismiss

    let athlete: AthleteProfile

    @State private var showVideoPlayer = false
    @State private var selectedVideo: HighlightVideo?

    private var videos: [HighlightVideo] {
        (athlete.highlightVideos ?? []).sorted { $0.sortOrder < $1.sortOrder }
    }

    var body: some View {
        VStack(spacing: 0) {
            ParadoxNavigationBar(
                title: athlete.fullName,
                trailing: {
                    Button("Done") { dismiss() }.buttonStyle(.paradoxLink)
                }
            )

            ScrollView {
                VStack(spacing: theme.spacing.xl) {
                    // Videos section
                    if !videos.isEmpty {
                        videosSection
                    }

                    // Profile card
                    profileSection

                    // Stats
                    if !athlete.stats.isEmpty {
                        statsSection
                    }

                    // Bio
                    if let bio = athlete.bio, !bio.isEmpty {
                        bioSection(bio: bio)
                    }

                    Spacer().frame(height: theme.spacing.xxxl)
                }
            }
        }
        .background(theme.color.background.primary.ignoresSafeArea())
        .fullScreenCover(item: $selectedVideo) { video in
            FullScreenVideoPlayerView(video: video)
        }
    }

    // MARK: - Sections

    private var videosSection: some View {
        VStack(alignment: .leading, spacing: theme.spacing.md) {
            Text("Highlight Videos")
                .paradoxText(theme.typography.headline)
                .foregroundStyle(theme.color.text.primary)
                .padding(.horizontal, theme.spacing.xl)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: theme.spacing.md) {
                    ForEach(videos) { video in
                        Button {
                            selectedVideo = video
                        } label: {
                            videoThumbnailCard(video: video)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, theme.spacing.xl)
            }
        }
    }

    private func videoThumbnailCard(video: HighlightVideo) -> some View {
        ZStack(alignment: .bottomLeading) {
            AsyncImage(url: video.thumbnailURL(width: 320)) { image in
                image.resizable().aspectRatio(16/9, contentMode: .fill)
            } placeholder: {
                Rectangle().fill(theme.color.surface.secondary)
            }
            .frame(width: 200, height: 112)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: theme.radius.lg))

            LinearGradient(colors: [.clear, .black.opacity(0.5)], startPoint: .top, endPoint: .bottom)
                .clipShape(RoundedRectangle(cornerRadius: theme.radius.lg))

            HStack {
                Image(systemName: "play.circle.fill")
                    .foregroundStyle(.white)
                    .font(.title3)
                if let dur = video.durationDisplay {
                    Text(dur)
                        .paradoxText(theme.typography.caption)
                        .foregroundStyle(.white)
                }
            }
            .padding(theme.spacing.sm)
        }
    }

    private var profileSection: some View {
        VStack(spacing: theme.spacing.lg) {
            // Avatar + name header
            HStack(spacing: theme.spacing.lg) {
                ParadoxAvatar(
                    url: athlete.profileImageURL.flatMap { URL(string: $0) },
                    fallback: athlete.initials
                )
                .controlSize(.extraLarge)

                VStack(alignment: .leading, spacing: theme.spacing.xs) {
                    Text(athlete.fullName)
                        .paradoxText(theme.typography.titleMedium)
                        .foregroundStyle(theme.color.text.primary)

                    HStack(spacing: theme.spacing.sm) {
                        ParadoxBadge(athlete.position, variant: .accent)
                        ParadoxBadge("Class of \(athlete.graduationYear)", variant: .neutral)
                    }
                }
                Spacer()
            }
            .padding(.horizontal, theme.spacing.xl)

            // Details
            ParadoxCard {
                VStack(spacing: theme.spacing.md) {
                    detailRow(icon: "building.columns", label: "School", value: "\(athlete.schoolName), \(athlete.schoolState)")
                    Divider()
                    detailRow(icon: "sportscourt", label: "Sport", value: athlete.sport.capitalized)
                    if let h = athlete.heightDisplay, let w = athlete.weightDisplay {
                        Divider()
                        HStack {
                            detailRow(icon: "ruler", label: "Height", value: h)
                            Spacer()
                            detailRow(icon: "scalemass", label: "Weight", value: w)
                        }
                    }
                }
            }
            .padding(.horizontal, theme.spacing.xl)
        }
    }

    private func detailRow(icon: String, label: String, value: String) -> some View {
        HStack(spacing: theme.spacing.sm) {
            Image(systemName: icon)
                .foregroundStyle(theme.color.accent.primary)
                .frame(width: 20)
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

    private var statsSection: some View {
        VStack(alignment: .leading, spacing: theme.spacing.md) {
            Text("Stats")
                .paradoxText(theme.typography.headline)
                .foregroundStyle(theme.color.text.primary)
                .padding(.horizontal, theme.spacing.xl)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: theme.spacing.md) {
                ForEach(Array(athlete.stats), id: \.key) { key, value in
                    ParadoxCard {
                        VStack(spacing: theme.spacing.xs) {
                            Text(value.displayString)
                                .paradoxText(theme.typography.titleSmall)
                                .foregroundStyle(theme.color.accent.primary)
                            Text(key)
                                .paradoxText(theme.typography.caption)
                                .foregroundStyle(theme.color.text.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .paradoxCardPadding(.cozy)
                }
            }
            .padding(.horizontal, theme.spacing.xl)
        }
    }

    private func bioSection(bio: String) -> some View {
        VStack(alignment: .leading, spacing: theme.spacing.md) {
            Text("About")
                .paradoxText(theme.typography.headline)
                .foregroundStyle(theme.color.text.primary)

            Text(bio)
                .paradoxText(theme.typography.body)
                .foregroundStyle(theme.color.text.secondary)
        }
        .padding(.horizontal, theme.spacing.xl)
    }
}
