import SwiftUI
import Charts
import ParadoxUI

struct EngagementView: View {
    @Environment(\.paradoxTheme) var theme

    @State private var selectedSignal: SignalType = .swipeRight

    private let athleteService = AthleteService.shared
    private let engagementService = EngagementService.shared
    private let authService = AuthService.shared

    var body: some View {
        VStack(spacing: 0) {
            ParadoxNavigationBar(title: "Activity", style: .large)

            if engagementService.isLoading {
                Spacer()
                ProgressView().tint(theme.color.accent.primary)
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: theme.spacing.xl) {
                        // Badge status
                        if let badge = athleteService.profile?.badge {
                            badgeCard(badge: badge)
                        }

                        // Recent interest notifications
                        if !engagementService.notifications.isEmpty {
                            recentInterestSection
                        }

                        // Summary cards
                        summaryCards

                        // Signal type picker
                        ParadoxSegmentedControl(
                            selection: $selectedSignal,
                            segments: [
                                .init(tag: .swipeRight, label: "Saves"),
                                .init(tag: .profileView, label: "Views"),
                            ]
                        )
                        .padding(.horizontal, theme.spacing.xl)

                        // Chart
                        chartSection

                        // Privacy note
                        privacyNote
                    }
                    .padding(.bottom, 100)
                }
            }
        }
        .background(theme.color.background.primary.ignoresSafeArea())
        .task {
            guard let id = athleteService.profile?.id else { return }
            try? await engagementService.fetchEngagement(athleteId: id)
        }
    }

    // MARK: - Sub Views

    private func badgeCard(badge: AthleteBadge) -> some View {
        ParadoxCard {
            HStack(spacing: theme.spacing.md) {
                Image(systemName: "rosette")
                    .font(.title2)
                    .foregroundStyle(theme.color.accent.primary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(badge.name)
                        .paradoxText(theme.typography.headline)
                        .foregroundStyle(theme.color.text.primary)
                    Text("Level \(badge.level) · Keep getting saves to level up")
                        .paradoxText(theme.typography.caption)
                        .foregroundStyle(theme.color.text.tertiary)
                }
                Spacer()
            }
        }
        .padding(.horizontal, theme.spacing.xl)
    }

    private var recentInterestSection: some View {
        VStack(alignment: .leading, spacing: theme.spacing.md) {
            Text("Recent Interest")
                .paradoxText(theme.typography.headline)
                .foregroundStyle(theme.color.text.primary)
                .padding(.horizontal, theme.spacing.xl)

            VStack(spacing: theme.spacing.sm) {
                ForEach(engagementService.notifications.prefix(10)) { notification in
                    ParadoxCard {
                        HStack(spacing: theme.spacing.md) {
                            ZStack {
                                Circle()
                                    .fill(theme.color.accent.primary.opacity(0.15))
                                    .frame(width: 40, height: 40)
                                Image(systemName: "bookmark.fill")
                                    .foregroundStyle(theme.color.accent.primary)
                                    .font(.system(size: 16))
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(notification.displayMessage)
                                    .paradoxText(theme.typography.body)
                                    .foregroundStyle(theme.color.text.primary)
                                Text(notification.timeAgoDisplay)
                                    .paradoxText(theme.typography.caption)
                                    .foregroundStyle(theme.color.text.tertiary)
                            }

                            Spacer()
                        }
                    }
                    .paradoxCardPadding(.cozy)
                    .padding(.horizontal, theme.spacing.xl)
                }
            }
        }
    }

    private var summaryCards: some View {
        HStack(spacing: theme.spacing.md) {
            statCard(
                label: "Saves",
                value: engagementService.totalSwipeRights,
                icon: "bookmark.fill",
                color: theme.color.accent.primary
            )
            statCard(
                label: "Profile Views",
                value: engagementService.totalProfileViews,
                icon: "eye.fill",
                color: theme.color.status.info
            )
        }
        .padding(.horizontal, theme.spacing.xl)
    }

    private func statCard(label: String, value: Int, icon: String, color: Color) -> some View {
        ParadoxCard {
            VStack(alignment: .leading, spacing: theme.spacing.sm) {
                HStack {
                    Image(systemName: icon).foregroundStyle(color)
                    Spacer()
                }
                Text("\(value)")
                    .paradoxText(theme.typography.titleLarge)
                    .foregroundStyle(theme.color.text.primary)
                Text(label)
                    .paradoxText(theme.typography.caption)
                    .foregroundStyle(theme.color.text.secondary)
                Text("Last 8 weeks")
                    .paradoxText(theme.typography.micro)
                    .foregroundStyle(theme.color.text.tertiary)
            }
        }
        .paradoxCardPadding(.cozy)
    }

    private var chartSection: some View {
        VStack(alignment: .leading, spacing: theme.spacing.md) {
            Text(selectedSignal == .swipeRight ? "Weekly Saves" : "Weekly Profile Views")
                .paradoxText(theme.typography.headline)
                .foregroundStyle(theme.color.text.primary)
                .padding(.horizontal, theme.spacing.xl)

            let data = engagementService.weeklyData
            if data.isEmpty {
                emptyChartState
            } else {
                Chart {
                    ForEach(data) { week in
                        BarMark(
                            x: .value("Week", week.weekLabel),
                            y: .value(
                                "Count",
                                selectedSignal == .swipeRight ? week.swipeRights : week.profileViews
                            )
                        )
                        .foregroundStyle(theme.color.accent.primary.gradient)
                        .cornerRadius(4)
                    }
                }
                .frame(height: 200)
                .chartXAxis {
                    AxisMarks(values: .automatic) { _ in
                        AxisValueLabel().foregroundStyle(theme.color.text.tertiary)
                    }
                }
                .chartYAxis {
                    AxisMarks(values: .automatic) { _ in
                        AxisValueLabel().foregroundStyle(theme.color.text.tertiary)
                        AxisGridLine().foregroundStyle(theme.color.border.subtle)
                    }
                }
                .padding(.horizontal, theme.spacing.xl)
            }
        }
    }

    private var emptyChartState: some View {
        ParadoxCard {
            VStack(spacing: theme.spacing.md) {
                Image(systemName: "chart.bar.xaxis")
                    .font(.largeTitle)
                    .foregroundStyle(theme.color.text.tertiary)
                Text("No activity yet")
                    .paradoxText(theme.typography.body)
                    .foregroundStyle(theme.color.text.secondary)
                Text("Publish your profile to start appearing in the discovery feed.")
                    .paradoxText(theme.typography.bodySmall)
                    .foregroundStyle(theme.color.text.tertiary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, theme.spacing.xl)
    }

    private var privacyNote: some View {
        HStack(spacing: theme.spacing.sm) {
            Image(systemName: "lock.shield")
                .foregroundStyle(theme.color.text.tertiary)
            Text("Coach names are kept private. You see school and sport only.")
                .paradoxText(theme.typography.caption)
                .foregroundStyle(theme.color.text.tertiary)
        }
        .padding(.horizontal, theme.spacing.xl)
    }
}
