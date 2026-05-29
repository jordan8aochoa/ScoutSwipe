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
                        // Summary cards
                        summaryCards

                        // Signal type picker
                        ParadoxSegmentedControl(
                            selection: $selectedSignal,
                            segments: [
                                .init(tag: .swipeRight, label: "Interested"),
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

    private var summaryCards: some View {
        HStack(spacing: theme.spacing.md) {
            statCard(
                label: "Interested Coaches",
                value: engagementService.totalSwipeRights,
                icon: "star.fill",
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
            Text(selectedSignal == .swipeRight ? "Weekly Interested Coaches" : "Weekly Profile Views")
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
                Text("Publish your profile to start appearing in coach feeds.")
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
            Text("Coach identities are always kept private. You only see aggregate counts.")
                .paradoxText(theme.typography.caption)
                .foregroundStyle(theme.color.text.tertiary)
        }
        .padding(.horizontal, theme.spacing.xl)
    }
}
