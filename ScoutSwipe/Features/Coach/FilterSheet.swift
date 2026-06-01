import SwiftUI
import ParadoxUI

struct FilterSheet: View {
    @Environment(\.paradoxTheme) var theme
    @Environment(\.dismiss) var dismiss

    @Binding var filters: FeedFilters
    let onApply: () -> Void

    // Local state — committed on Apply
    @State private var localPositions: [String] = []
    @State private var localGradYears: [Int] = []
    @State private var localState: String?
    @State private var localMinHeight: Int?
    @State private var localMinWeight: Int?
    @State private var localMaxForty: Double?
    @State private var localMinGPA: Double?

    private var currentYear: Int { Calendar.current.component(.year, from: Date()) }
    private var gradYearOptions: [Int] { Array(currentYear...(currentYear + 5)) }

    private let heightOptions: [(label: String, inches: Int)] = [
        ("5'8\"", 68), ("5'10\"", 70), ("6'0\"", 72),
        ("6'2\"", 74), ("6'4\"", 76), ("6'6\"", 78)
    ]
    private let weightOptions: [Int] = [150, 175, 200, 225, 250, 275]
    private let fortyOptions: [Double] = [4.3, 4.4, 4.5, 4.6, 4.7, 4.8, 4.9]
    private let gpaOptions: [Double] = [2.0, 2.5, 3.0, 3.2, 3.5, 3.8]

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

                    // Position
                    filterSection("Position") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: theme.spacing.sm) {
                                ForEach(footballPositions, id: \.self) { pos in
                                    chipToggle(label: pos, isSelected: localPositions.contains(pos)) {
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

                    // Class Year
                    filterSection("Class Year") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: theme.spacing.sm) {
                                ForEach(gradYearOptions, id: \.self) { year in
                                    chipToggle(label: "\(year)", isSelected: localGradYears.contains(year)) {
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

                    // Min Height
                    filterSection("Min Height") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: theme.spacing.sm) {
                                ForEach(heightOptions, id: \.inches) { option in
                                    chipToggle(
                                        label: option.label,
                                        isSelected: localMinHeight == option.inches
                                    ) {
                                        localMinHeight = localMinHeight == option.inches ? nil : option.inches
                                    }
                                }
                            }
                            .padding(.horizontal, theme.spacing.xl)
                        }
                    }

                    // Min Weight
                    filterSection("Min Weight") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: theme.spacing.sm) {
                                ForEach(weightOptions, id: \.self) { lbs in
                                    chipToggle(
                                        label: "\(lbs) lbs",
                                        isSelected: localMinWeight == lbs
                                    ) {
                                        localMinWeight = localMinWeight == lbs ? nil : lbs
                                    }
                                }
                            }
                            .padding(.horizontal, theme.spacing.xl)
                        }
                    }

                    // Max 40 Time
                    filterSection("Max 40 Time") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: theme.spacing.sm) {
                                ForEach(fortyOptions, id: \.self) { time in
                                    chipToggle(
                                        label: String(format: "%.1fs", time),
                                        isSelected: localMaxForty == time
                                    ) {
                                        localMaxForty = localMaxForty == time ? nil : time
                                    }
                                }
                            }
                            .padding(.horizontal, theme.spacing.xl)
                        }
                    }

                    // Min GPA
                    filterSection("Min GPA") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: theme.spacing.sm) {
                                ForEach(gpaOptions, id: \.self) { gpa in
                                    chipToggle(
                                        label: String(format: "%.1f+", gpa),
                                        isSelected: localMinGPA == gpa
                                    ) {
                                        localMinGPA = localMinGPA == gpa ? nil : gpa
                                    }
                                }
                            }
                            .padding(.horizontal, theme.spacing.xl)
                        }
                    }
                }
                .padding(.bottom, theme.spacing.xxxxl)
            }
        }
        .background(theme.color.background.primary.ignoresSafeArea())
        .onAppear {
            localPositions  = filters.positions
            localGradYears  = filters.gradYears
            localState      = filters.state
            localMinHeight  = filters.minHeightInches
            localMinWeight  = filters.minWeightLbs
            localMaxForty   = filters.maxFortyTime
            localMinGPA     = filters.minGPA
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
        filters.positions       = localPositions
        filters.gradYears       = localGradYears
        filters.state           = localState
        filters.minHeightInches = localMinHeight
        filters.minWeightLbs    = localMinWeight
        filters.maxFortyTime    = localMaxForty
        filters.minGPA          = localMinGPA
        onApply()
        dismiss()
    }

    private func reset() {
        localPositions  = []
        localGradYears  = []
        localState      = nil
        localMinHeight  = nil
        localMinWeight  = nil
        localMaxForty   = nil
        localMinGPA     = nil
    }
}
