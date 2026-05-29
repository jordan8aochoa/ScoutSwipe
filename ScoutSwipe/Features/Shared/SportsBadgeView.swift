import SwiftUI
import ParadoxUI

/// Compact chip for displaying stat key-value pairs on athlete cards.
struct SportsBadgeView: View {
    @Environment(\.paradoxTheme) var theme

    let icon: String?
    let label: String

    var body: some View {
        HStack(spacing: theme.spacing.xs) {
            if let icon {
                Image(systemName: icon)
                    .font(.caption2)
                    .foregroundStyle(theme.color.accent.primary)
            }
            Text(label)
                .paradoxText(theme.typography.caption)
                .foregroundStyle(theme.color.text.secondary)
        }
        .padding(.horizontal, theme.spacing.sm)
        .padding(.vertical, theme.spacing.xxs)
        .background(
            Capsule()
                .fill(theme.color.surface.secondary)
        )
    }
}
