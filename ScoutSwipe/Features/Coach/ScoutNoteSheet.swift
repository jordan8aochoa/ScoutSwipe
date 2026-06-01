import SwiftUI
import ParadoxUI

struct ScoutNoteSheet: View {
    @Environment(\.paradoxTheme) var theme
    @Environment(\.dismiss) var dismiss

    let athlete: AthleteProfile
    let initialNote: String
    let onSave: (String) -> Void

    @State private var note: String = ""

    var body: some View {
        VStack(spacing: 0) {
            ParadoxNavigationBar(
                title: athlete.fullName,
                subtitle: "\(athlete.position) · \(athlete.schoolName)",
                leading: {
                    Button("Cancel") { dismiss() }.buttonStyle(.paradoxLink)
                },
                trailing: {
                    Button("Save") {
                        onSave(note)
                        dismiss()
                    }
                    .buttonStyle(.paradoxPrimary)
                    .controlSize(.small)
                }
            )

            VStack(alignment: .leading, spacing: theme.spacing.sm) {
                Text("Private Note")
                    .paradoxText(theme.typography.label)
                    .foregroundStyle(theme.color.text.secondary)

                TextEditor(text: $note)
                    .paradoxTextFieldStyle()
                    .frame(minHeight: 140)

                Text("Only visible to you — never shared with the athlete.")
                    .paradoxText(theme.typography.caption)
                    .foregroundStyle(theme.color.text.tertiary)
            }
            .padding(theme.spacing.xl)

            Spacer()
        }
        .background(theme.color.background.primary.ignoresSafeArea())
        .onAppear { note = initialNote }
    }
}
