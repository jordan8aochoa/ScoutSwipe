import SwiftUI
import ParadoxUI
import Supabase

struct ReportView: View {
    @Environment(\.paradoxTheme) var theme

    let athleteName: String
    let athleteId: UUID
    var onDismiss: () -> Void

    @State private var selectedReason: ReportReason?
    @State private var additionalInfo = ""
    @State private var isSubmitting = false
    @State private var submitted = false

    enum ReportReason: String, CaseIterable, Identifiable {
        case inappropriateContent = "Inappropriate or offensive content"
        case fakeProfile = "Fake or misleading profile"
        case underage = "User appears to be under 13"
        case harassment = "Harassment or bullying"
        case spam = "Spam or scam"
        case other = "Other"

        var id: String { rawValue }
    }

    var body: some View {
        VStack(spacing: 0) {
            ParadoxNavigationBar(
                title: submitted ? "Report Submitted" : "Report Profile",
                leading: {
                    Button("Cancel") { onDismiss() }.buttonStyle(.paradoxLink)
                }
            )

            if submitted {
                submittedView
            } else {
                reportForm
            }
        }
        .background(theme.color.background.primary.ignoresSafeArea())
    }

    private var reportForm: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.xl) {
                Text("Why are you reporting \(athleteName)?")
                    .paradoxText(theme.typography.headline)
                    .foregroundStyle(theme.color.text.primary)

                VStack(spacing: theme.spacing.xs) {
                    ForEach(ReportReason.allCases) { reason in
                        Button {
                            selectedReason = reason
                        } label: {
                            HStack {
                                Text(reason.rawValue)
                                    .paradoxText(theme.typography.body)
                                    .foregroundStyle(theme.color.text.primary)
                                    .multilineTextAlignment(.leading)
                                Spacer()
                                Image(systemName: selectedReason == reason ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(selectedReason == reason ? theme.color.accent.primary : theme.color.text.tertiary)
                            }
                            .padding(theme.spacing.md)
                            .background(
                                selectedReason == reason
                                    ? theme.color.accent.primarySubtle
                                    : theme.color.surface.raised
                            )
                            .clipShape(RoundedRectangle(cornerRadius: theme.radius.md))
                        }
                        .buttonStyle(.plain)
                    }
                }

                if selectedReason != nil {
                    VStack(alignment: .leading, spacing: theme.spacing.xs) {
                        Text("Additional details (optional)")
                            .paradoxText(theme.typography.label)
                            .foregroundStyle(theme.color.text.secondary)
                        TextField("Describe the issue...", text: $additionalInfo, axis: .vertical)
                            .paradoxTextFieldStyle()
                            .lineLimit(4, reservesSpace: true)
                    }

                    Button("Submit Report") {
                        Task { await submitReport() }
                    }
                    .buttonStyle(.paradoxPrimary)
                    .controlSize(.large)
                    .paradoxLoading(isSubmitting)
                    .disabled(isSubmitting)
                }

                Text("Reports are reviewed by our team within 24 hours. We take all reports seriously to keep ScoutSwipe safe.")
                    .paradoxText(theme.typography.caption)
                    .foregroundStyle(theme.color.text.tertiary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }
            .padding(theme.spacing.xl)
        }
    }

    private var submittedView: some View {
        VStack(spacing: theme.spacing.xl) {
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 64))
                .foregroundStyle(theme.color.status.success)
            Text("Report Received")
                .paradoxText(theme.typography.titleMedium)
                .foregroundStyle(theme.color.text.primary)
            Text("Thank you for helping keep ScoutSwipe safe. Our team will review this report within 24 hours.")
                .paradoxText(theme.typography.body)
                .foregroundStyle(theme.color.text.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, theme.spacing.xxxl)
            Button("Done") { onDismiss() }
                .buttonStyle(.paradoxPrimary)
                .controlSize(.large)
            Spacer()
        }
    }

    private func submitReport() async {
        guard let reason = selectedReason else { return }
        isSubmitting = true
        defer { isSubmitting = false }

        // Insert report into Supabase
        let supabase = SupabaseService.shared.client
        let record: [String: AnyJSON] = [
            "athlete_id": .string(athleteId.uuidString),
            "reason": .string(reason.rawValue),
            "details": .string(additionalInfo),
        ]
        _ = try? await supabase.from("reports").insert(record).execute()

        submitted = true
    }
}
