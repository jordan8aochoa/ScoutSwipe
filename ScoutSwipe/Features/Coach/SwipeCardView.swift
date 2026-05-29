import SwiftUI
import AVKit
import ParadoxUI

struct SwipeCardView: View {
    @Environment(\.paradoxTheme) var theme

    let athlete: AthleteProfile
    var isTop: Bool = false          // drives autoplay
    var isPreview: Bool = false

    var firstVideo: HighlightVideo? {
        athlete.highlightVideos?.sorted { $0.sortOrder < $1.sortOrder }.first
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 0) {
                // ── Video section (full-width, ~65% of screen) ──
                videoSection

                // ── Athlete info (scrollable below) ──
                infoSection
                    .padding(theme.spacing.lg)
            }
        }
        .background(theme.color.surface.raised)
        .clipShape(RoundedRectangle(cornerRadius: theme.radius.xl))
        .overlay(
            RoundedRectangle(cornerRadius: theme.radius.xl)
                .stroke(theme.color.border.subtle, lineWidth: 1)
        )
        .paradoxShadow(theme.elevation.level3)
    }

    // MARK: - Video Section

    private var videoSection: some View {
        ZStack(alignment: .bottom) {
            if let video = firstVideo {
                // Auto-playing inline player capped at 60 seconds
                FeedVideoPlayerView(video: video, autoPlay: isTop && !isPreview)
                    .frame(maxWidth: .infinity)
                    .frame(height: UIScreen.main.bounds.height * 0.62)
                    .clipped()
            } else {
                // No video — avatar placeholder
                ZStack {
                    Rectangle().fill(theme.color.accent.primarySubtle)
                    VStack(spacing: theme.spacing.sm) {
                        ParadoxAvatar(
                            url: athlete.profileImageURL.flatMap { URL(string: $0) },
                            fallback: athlete.initials
                        )
                        .controlSize(.extraLarge)
                        Text("No highlight video yet")
                            .paradoxText(theme.typography.bodySmall)
                            .foregroundStyle(theme.color.text.tertiary)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: UIScreen.main.bounds.height * 0.62)
            }

            // Bottom gradient fade into info section
            LinearGradient(
                colors: [.clear, .black.opacity(0.75)],
                startPoint: .center,
                endPoint: .bottom
            )
            .frame(height: 120)

            // Top-left: "1 min preview" + "Watch Full" button
            if firstVideo != nil {
                VStack {
                    HStack(spacing: theme.spacing.sm) {
                        Label("1 min preview", systemImage: "clock")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(.black.opacity(0.5))
                            .clipShape(Capsule())

                        Button {
                            NotificationCenter.default.post(name: .showFullVideo, object: firstVideo)
                        } label: {
                            Label("Watch Full", systemImage: "play.rectangle.fill")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(theme.color.accent.primary.opacity(0.85))
                                .clipShape(Capsule())
                        }
                        Spacer()
                    }
                    .padding(.horizontal, theme.spacing.md)
                    .padding(.top, theme.spacing.md)
                    Spacer()
                }
            }

            // Name + position pinned over bottom of video
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(athlete.fullName)
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(.white)
                    Text("\(athlete.position) · \(athlete.sport.capitalized)")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.85))
                }
                Spacer()
                ParadoxBadge("'\(String(athlete.graduationYear).suffix(2))", variant: .accent)
            }
            .padding(.horizontal, theme.spacing.lg)
            .padding(.bottom, theme.spacing.lg)
        }
    }

    // MARK: - Info Section

    private var infoSection: some View {
        VStack(alignment: .leading, spacing: theme.spacing.lg) {

            // School
            HStack(spacing: theme.spacing.xs) {
                Image(systemName: "building.columns")
                    .font(.subheadline)
                    .foregroundStyle(theme.color.text.tertiary)
                Text("\(athlete.schoolName) · \(athlete.schoolState)")
                    .paradoxText(theme.typography.body)
                    .foregroundStyle(theme.color.text.secondary)
            }

            // Physical stats
            if athlete.heightInches != nil || athlete.weightLbs != nil {
                HStack(spacing: theme.spacing.md) {
                    if let h = athlete.heightDisplay {
                        SportsBadgeView(icon: "ruler", label: h)
                    }
                    if let w = athlete.weightDisplay {
                        SportsBadgeView(icon: "scalemass", label: w)
                    }
                }
            }

            // Stat chips
            if !athlete.stats.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: theme.spacing.sm) {
                        ForEach(Array(athlete.stats.prefix(6)), id: \.key) { key, value in
                            SportsBadgeView(icon: nil, label: "\(key): \(value.displayString)")
                        }
                    }
                }
            }

            // Bio
            if let bio = athlete.bio, !bio.isEmpty {
                Text(bio)
                    .paradoxText(theme.typography.body)
                    .foregroundStyle(theme.color.text.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // Full video link
            if let video = firstVideo {
                Divider()
                    .background(theme.color.border.subtle)

                fullVideoLink(video: video)
            }

            // Contact info
            if let contact = athlete.contactInfo, !contact.isEmpty {
                Divider()
                    .background(theme.color.border.subtle)

                contactSection(contact: contact)
            }

            // Bottom padding so content clears action buttons
            Spacer(minLength: 100)
        }
    }

    private func fullVideoLink(video: HighlightVideo) -> some View {
        HStack {
            Image(systemName: "play.rectangle.fill")
                .foregroundStyle(theme.color.accent.primary)
            Text("Watch full highlight reel")
                .paradoxText(theme.typography.bodySmall)
                .foregroundStyle(theme.color.accent.primary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(theme.color.text.tertiary)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            NotificationCenter.default.post(
                name: .showFullVideo,
                object: video
            )
        }
    }

    private func contactSection(contact: [String: String]) -> some View {
        VStack(alignment: .leading, spacing: theme.spacing.sm) {
            Text("Contact")
                .paradoxText(theme.typography.label)
                .foregroundStyle(theme.color.text.tertiary)

            if let hudl = contact["hudl"] {
                contactRowLink(icon: "film.stack", label: "Hudl", value: hudl, url: hudl)
            }
            if let instagram = contact["instagram"] {
                contactRow(icon: "camera", label: "Instagram", value: instagram)
            }
            if let twitter = contact["twitter"] {
                contactRow(icon: "bird", label: "X / Twitter", value: twitter)
            }
            if let tiktok = contact["tiktok"] {
                contactRow(icon: "music.note", label: "TikTok", value: tiktok)
            }
            if let facebook = contact["facebook"] {
                contactRow(icon: "person.crop.rectangle", label: "Facebook", value: facebook)
            }
            if let email = contact["email"] {
                contactRow(icon: "envelope", label: "Email", value: email)
            }
            if let phone = contact["athletic_dept_phone"] {
                contactRow(icon: "phone", label: "Athletic Dept.", value: phone)
            }
        }
    }

    private func contactRow(icon: String, label: String, value: String) -> some View {
        HStack(spacing: theme.spacing.sm) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(theme.color.accent.primary)
                .frame(width: 20)
            Text(label)
                .paradoxText(theme.typography.bodySmall)
                .foregroundStyle(theme.color.text.tertiary)
            Spacer()
            Text(value)
                .paradoxText(theme.typography.bodySmall)
                .foregroundStyle(theme.color.text.primary)
        }
    }

    private func contactRowLink(icon: String, label: String, value: String, url urlString: String) -> some View {
        HStack(spacing: theme.spacing.sm) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(theme.color.accent.primary)
                .frame(width: 20)
            Text(label)
                .paradoxText(theme.typography.bodySmall)
                .foregroundStyle(theme.color.text.tertiary)
            Spacer()
            if let url = URL(string: urlString.hasPrefix("http") ? urlString : "https://\(urlString)") {
                Link(value, destination: url)
                    .paradoxText(theme.typography.bodySmall)
                    .foregroundStyle(theme.color.accent.primary)
            } else {
                Text(value)
                    .paradoxText(theme.typography.bodySmall)
                    .foregroundStyle(theme.color.text.primary)
            }
        }
    }
}

// MARK: - Notification name

extension Notification.Name {
    static let showFullVideo = Notification.Name("showFullVideo")
}
