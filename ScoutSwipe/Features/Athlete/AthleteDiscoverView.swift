import SwiftUI
import ParadoxUI

struct AthleteDiscoverView: View {
    @Environment(\.paradoxTheme) var theme
    @Environment(AppState.self) var appState

    @State private var fullScreenVideo: HighlightVideo?
    @State private var cardOffsets: [UUID: CGSize] = [:]
    @State private var cardRotations: [UUID: Double] = [:]

    private let discoverService = AthleteDiscoverService.shared
    private let athleteService = AthleteService.shared
    private let authService = AuthService.shared

    private var myAthleteId: UUID? { athleteService.profile?.id }
    private var topCards: [AthleteProfile] { Array(discoverService.cards.prefix(3)) }

    var body: some View {
        VStack(spacing: 0) {
            ParadoxNavigationBar(title: "Discover Athletes")

            if discoverService.isLoading && discoverService.cards.isEmpty {
                loadingState
            } else if discoverService.cards.isEmpty {
                emptyState
            } else {
                ZStack(alignment: .bottom) {
                    // Card stack
                    ForEach(Array(topCards.enumerated().reversed()), id: \.element.id) { index, athlete in
                        let isTop = index == 0
                        SwipeCardView(athlete: athlete, isTop: isTop)
                            .padding(.horizontal, isTop ? 0 : theme.spacing.xl)
                            .scaleEffect(isTop ? 1.0 : 1.0 - (CGFloat(index) * 0.03))
                            .offset(y: CGFloat(index) * 8)
                            .swipeGesture(
                                offset: Binding(
                                    get: { cardOffsets[athlete.id] ?? .zero },
                                    set: { cardOffsets[athlete.id] = $0 }
                                ),
                                rotation: Binding(
                                    get: { cardRotations[athlete.id] ?? 0 },
                                    set: { cardRotations[athlete.id] = $0 }
                                )
                            ) { direction in
                                handleSwipe(athlete: athlete, direction: direction)
                            }
                            .disabled(!isTop)
                            .zIndex(isTop ? 10 : Double(3 - index))
                    }

                    // Skip / Like buttons
                    actionButtons
                        .padding(.bottom, theme.spacing.xxxl)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea(edges: .bottom)
            }
        }
        .background(theme.color.background.primary.ignoresSafeArea())
        .fullScreenCover(item: $fullScreenVideo) { video in
            FullScreenVideoPlayerView(video: video)
        }
        .onReceive(NotificationCenter.default.publisher(for: .showFullVideo)) { note in
            fullScreenVideo = note.object as? HighlightVideo
        }
        .task {
            if let userId = authService.currentUser?.id {
                if athleteService.profile == nil {
                    try? await athleteService.fetchProfile(userId: userId)
                }
                await discoverService.loadFeed(reset: true)
            }
        }
    }

    // MARK: - Sub Views

    private var loadingState: some View {
        VStack {
            Spacer()
            ProgressView().tint(theme.color.accent.primary)
            Text("Finding athletes...")
                .paradoxText(theme.typography.bodySmall)
                .foregroundStyle(theme.color.text.tertiary)
                .padding(.top, theme.spacing.md)
            Spacer()
        }
    }

    private var emptyState: some View {
        VStack(spacing: theme.spacing.xl) {
            Spacer()
            Image(systemName: "person.3")
                .font(.system(size: 64))
                .foregroundStyle(theme.color.text.tertiary)
            Text("You've seen everyone!")
                .paradoxText(theme.typography.titleMedium)
                .foregroundStyle(theme.color.text.primary)
            Text("Check back later as new athletes join ScoutSwipe.")
                .paradoxText(theme.typography.body)
                .foregroundStyle(theme.color.text.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, theme.spacing.xxxl)
            Spacer()
        }
    }

    private var actionButtons: some View {
        HStack(spacing: theme.spacing.xxxl) {
            // Skip
            Button {
                if let top = discoverService.cards.first {
                    triggerSwipe(athlete: top, direction: .pass)
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(theme.color.status.error)
                    .frame(width: 64, height: 64)
                    .background(Circle().fill(theme.color.surface.raised).paradoxShadow(theme.elevation.level2))
            }
            .buttonStyle(.plain)

            // Like (heart)
            Button {
                if let top = discoverService.cards.first {
                    triggerSwipe(athlete: top, direction: .interested)
                }
            } label: {
                Image(systemName: "heart.fill")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 72, height: 72)
                    .background(Circle().fill(Color.pink).paradoxShadow(theme.elevation.level2))
            }
            .buttonStyle(.plain)
        }
        .padding(.bottom, theme.spacing.xl)
    }

    // MARK: - Swipe Actions

    private func handleSwipe(athlete: AthleteProfile, direction: SwipeDirection) {
        cardOffsets.removeValue(forKey: athlete.id)
        cardRotations.removeValue(forKey: athlete.id)
        Task {
            if direction == .interested, let id = myAthleteId {
                await discoverService.recordLike(myAthleteId: id, likedAthlete: athlete)
            } else {
                discoverService.skip(athlete: athlete)
            }
        }
    }

    private func triggerSwipe(athlete: AthleteProfile, direction: SwipeDirection) {
        let targetX: CGFloat = direction == .interested ? 600 : -600
        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
            cardOffsets[athlete.id] = CGSize(width: targetX, height: -100)
            cardRotations[athlete.id] = direction == .interested ? 20 : -20
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            handleSwipe(athlete: athlete, direction: direction)
        }
    }
}
