import SwiftUI
import ParadoxUI

struct SwipeFeedView: View {
    @Environment(\.paradoxTheme) var theme

    @State private var showFilters = false
    @State private var fullScreenVideo: HighlightVideo?
    @State private var cardOffsets: [UUID: CGSize] = [:]
    @State private var cardRotations: [UUID: Double] = [:]
    @State private var saveOnboardingAthlete: AthleteProfile?
    @State private var showProfileSetup = false
    @AppStorage("hasSeenSaveOnboarding") private var hasSeenSaveOnboarding = false

    private let feedService = SwipeFeedService.shared
    private let scoutService = ScoutService.shared
    private let authService = AuthService.shared

    private var scoutProfile: ScoutProfile? { scoutService.profile }
    private var topCards: [AthleteProfile] { Array(feedService.cards.prefix(3)) }

    var body: some View {
        VStack(spacing: 0) {
            ParadoxNavigationBar(
                title: "Discover",
                trailing: {
                    Button(action: { showFilters = true }) {
                        Image(systemName: "slider.horizontal.3")
                    }
                    .buttonStyle(.paradoxGhost)
                    .controlSize(.small)
                }
            )

            if feedService.filters.isActive {
                activeFilterBar
            }

            if feedService.isLoading {
                loadingState
            } else if feedService.cards.isEmpty {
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

                    // Undo + action buttons
                    VStack(spacing: theme.spacing.md) {
                        if feedService.lastPassed != nil {
                            undoButton
                        }
                        actionButtons
                    }
                    .padding(.bottom, theme.spacing.xxxl)
                    .animation(.spring(response: 0.35, dampingFraction: 0.8), value: feedService.lastPassed?.id)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea(edges: .bottom)
            }
        }
        .background(theme.color.background.primary.ignoresSafeArea())
        .sheet(isPresented: $showFilters) {
            FilterSheet(filters: Binding(
                get: { feedService.filters },
                set: { feedService.filters = $0 }
            )) {
                Task { await feedService.loadFeed(reset: true) }
            }
        }
        .fullScreenCover(item: $fullScreenVideo) { video in
            FullScreenVideoPlayerView(video: video)
        }
        .sheet(item: $saveOnboardingAthlete) { athlete in
            SaveOnboardingSheet(
                athlete: athlete,
                onViewSaved: {
                    NotificationCenter.default.post(name: .navigateToSaved, object: nil)
                },
                onKeepSwiping: {}
            )
            .presentationDetents([.medium])
        }
        .onReceive(NotificationCenter.default.publisher(for: .showFullVideo)) { note in
            fullScreenVideo = note.object as? HighlightVideo
        }
        .fullScreenCover(isPresented: $showProfileSetup) {
            ScoutProfileSetupView(onComplete: {
                showProfileSetup = false
                Task { await feedService.loadFeed(reset: true) }
            })
            .environment(AppState.shared)
        }
        .task {
            if let userId = authService.currentUser?.id {
                if scoutService.profile == nil {
                    try? await scoutService.fetchProfile(userId: userId)
                }
                if scoutService.profile == nil {
                    showProfileSetup = true
                    return
                }
                await feedService.loadFeed(reset: true)
            }
        }
    }

    // MARK: - Sub Views

    private var activeFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: theme.spacing.sm) {
                ForEach(feedService.filters.activeChips, id: \.label) { chip in
                    Button {
                        chip.remove(&feedService.filters)
                        Task { await feedService.loadFeed(reset: true) }
                    } label: {
                        HStack(spacing: 4) {
                            Text(chip.label)
                                .paradoxText(theme.typography.label)
                                .foregroundStyle(theme.color.text.inverse)
                            Image(systemName: "xmark")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(theme.color.text.inverse.opacity(0.8))
                        }
                        .padding(.horizontal, theme.spacing.md)
                        .padding(.vertical, theme.spacing.xs)
                        .background(Capsule().fill(theme.color.accent.primary))
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    feedService.filters = FeedFilters()
                    Task { await feedService.loadFeed(reset: true) }
                } label: {
                    Text("Clear All")
                        .paradoxText(theme.typography.label)
                        .foregroundStyle(theme.color.accent.primary)
                        .padding(.horizontal, theme.spacing.md)
                        .padding(.vertical, theme.spacing.xs)
                        .background(Capsule().strokeBorder(theme.color.accent.primary, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, theme.spacing.xl)
            .padding(.vertical, theme.spacing.sm)
        }
        .background(theme.color.surface.secondary)
    }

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
            Text("Check back later or adjust your filters to find more athletes.")
                .paradoxText(theme.typography.body)
                .foregroundStyle(theme.color.text.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, theme.spacing.xxxl)
            Button("Adjust Filters") { showFilters = true }
                .buttonStyle(.paradoxSecondary)
            Spacer()
        }
    }

    private var undoButton: some View {
        Button {
            guard let coachId = scoutProfile?.id else { return }
            Task { await feedService.undoLastPass(coachId: coachId) }
        } label: {
            HStack(spacing: theme.spacing.xs) {
                Image(systemName: "arrow.uturn.backward")
                    .font(.system(size: 13, weight: .semibold))
                Text("Undo Pass")
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(theme.color.text.secondary)
            .padding(.horizontal, theme.spacing.lg)
            .padding(.vertical, theme.spacing.sm)
            .background(
                Capsule()
                    .fill(theme.color.surface.raised)
                    .paradoxShadow(theme.elevation.level1)
            )
        }
        .buttonStyle(.plain)
        .transition(.scale.combined(with: .opacity))
    }

    private var actionButtons: some View {
        HStack(spacing: theme.spacing.xxxl) {
            Button {
                if let top = feedService.cards.first { triggerSwipe(athlete: top, direction: .pass) }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(theme.color.status.error)
                    .frame(width: 64, height: 64)
                    .background(Circle().fill(theme.color.surface.raised).paradoxShadow(theme.elevation.level2))
            }
            .buttonStyle(.plain)

            Button {
                if let top = feedService.cards.first { triggerSwipe(athlete: top, direction: .interested) }
            } label: {
                Image(systemName: "checkmark")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 72, height: 72)
                    .background(Circle().fill(theme.color.accent.primary).paradoxShadow(theme.elevation.level2))
            }
            .buttonStyle(.plain)
        }
        .padding(.bottom, theme.spacing.xl)
    }

    // MARK: - Swipe Actions

    private func handleSwipe(athlete: AthleteProfile, direction: SwipeDirection) {
        guard let coachId = scoutProfile?.id else { return }
        cardOffsets.removeValue(forKey: athlete.id)
        cardRotations.removeValue(forKey: athlete.id)
        Task {
            await feedService.recordSwipe(coachId: coachId, athlete: athlete, direction: direction)
        }
        if direction == .interested && !hasSeenSaveOnboarding {
            hasSeenSaveOnboarding = true
            saveOnboardingAthlete = athlete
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
