import SwiftUI
import ParadoxUI

struct FilterSheet: View {
    @Environment(\.paradoxTheme) var theme
    @Environment(\.dismiss) var dismiss

    @Binding var filters: FeedFilters
    let onApply: () -> Void

    // Local state — committed on Apply
    @State private var localSport: String?
    @State private var localPositions: [String] = []
    @State private var localGradYears: [Int] = []
    @State private var localState: String?

    private var selectedSport: Sport? {
        guard let s = localSport else { return nil }
        return Sport(rawValue: s)
    }

    private var availablePositions: [String] {
        selectedSport?.positions ?? []
    }

    private var currentYear: Int { Calendar.current.component(.year, from: Date()) }
    private var gradYearOptions: [Int] { Array(currentYear...(currentYear + 5)) }

    var body: some View {
        VStack(spacing: 0) {
            // Handle
            RoundedRectangle(cornerRadius: 3)
                .fill(theme.color.border.default)
                .frame(width: 40, height: 5)
                .padding(.top, theme.spacing.md)

            ParadoxNavigationBar(
                title: "Filter Athletes",
                leading: {
                    Button("Reset") { reset() }.buttonStyle(.paradoxLink)
                },
                trailing: {
                    Button("Apply") { apply() }.buttonStyle(.paradoxPrimary).controlSize(.small)
                }
            )

            ScrollView {
                VStack(alignment: .leading, spacing: theme.spacing.xl) {
                    // Sport
                    filterSection("Sport") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: theme.spacing.sm) {
                                ForEach(Sport.allCases, id: \.self) { sport in
                                    chipToggle(
                                        label: sport.displayName,
                                        isSelected: localSport == sport.rawValue
                                    ) {
                                        localSport = localSport == sport.rawValue ? nil : sport.rawValue
                                        localPositions = [] // reset positions when sport changes
                                    }
                                }
                            }
                            .padding(.horizontal, theme.spacing.xl)
                        }
                    }

                    // Positions (only if sport selected)
                    if !availablePositions.isEmpty {
                        filterSection("Positions") {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: theme.spacing.sm) {
                                    ForEach(availablePositions, id: \.self) { pos in
                                        chipToggle(
                                            label: pos,
                                            isSelected: localPositions.contains(pos)
                                        ) {
                                            if localPositions.contains(pos) {
                                                localPositions.removeAll { $0 == pos }
                                            } else {
                                                localPositions.append(pos)
                                            }
                                        }
                                    }
                                }
                                .padding(.horizontal, theme.spacing.xl)
                            }
                        }
                    }

                    // Graduation Years
                    filterSection("Class Year") {
                        HStack(spacing: theme.spacing.sm) {
                            ForEach(gradYearOptions, id: \.self) { year in
                                chipToggle(
                                    label: "\(year)",
                                    isSelected: localGradYears.contains(year)
                                ) {
                                    if localGradYears.contains(year) {
                                        localGradYears.removeAll { $0 == year }
                                    } else {
                                        localGradYears.append(year)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, theme.spacing.xl)
                    }

                    // State
                    filterSection("State") {
                        Picker("State", selection: $localState) {
                            Text("All States").tag(Optional<String>.none)
                            ForEach(USStates.all, id: \.code) { state in
                                Text(state.name).tag(Optional(state.code))
                            }
                        }
                        .pickerStyle(.menu)
                        .padding(.horizontal, theme.spacing.xl)
                    }
                }
                .padding(.bottom, theme.spacing.xxxxl)
            }
        }
        .background(theme.color.background.primary.ignoresSafeArea())
        .onAppear {
            localSport = filters.sport
            localPositions = filters.positions
            localGradYears = filters.gradYears
            localState = filters.state
        }
    }

    // MARK: - Helpers

    private func filterSection<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: theme.spacing.md) {
            Text(title)
                .paradoxText(theme.typography.headline)
                .foregroundStyle(theme.color.text.primary)
                .padding(.horizontal, theme.spacing.xl)
            content()
        }
    }

    private func chipToggle(label: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .paradoxText(theme.typography.label)
                .foregroundStyle(isSelected ? theme.color.text.inverse : theme.color.text.primary)
                .padding(.horizontal, theme.spacing.md)
                .padding(.vertical, theme.spacing.sm)
                .background(
                    Capsule()
                        .fill(isSelected ? theme.color.accent.primary : theme.color.surface.secondary)
                )
        }
        .buttonStyle(.plain)
        .paradoxAnimation(.spring(response: 0.28, dampingFraction: 0.86), value: isSelected)
    }

    private func apply() {
        filters.sport = localSport
        filters.positions = localPositions
        filters.gradYears = localGradYears
        filters.state = localState
        onApply()
        dismiss()
    }

    private func reset() {
        localSport = nil
        localPositions = []
        localGradYears = []
        localState = nil
    }
}
