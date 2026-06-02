import SwiftUI
import ParadoxUI

enum ParadoxNavigationBarStyle {
    case regular
    case large
}

struct ParadoxNavigationBar: View {
    @Environment(\.paradoxTheme) private var theme

    private let title: String
    private let subtitle: String?
    private let style: ParadoxNavigationBarStyle
    private let leading: AnyView?
    private let trailing: AnyView?

    init(title: String, subtitle: String? = nil, style: ParadoxNavigationBarStyle = .regular) {
        self.title = title
        self.subtitle = subtitle
        self.style = style
        self.leading = nil
        self.trailing = nil
    }

    init<Leading: View>(
        title: String,
        subtitle: String? = nil,
        style: ParadoxNavigationBarStyle = .regular,
        @ViewBuilder leading: () -> Leading
    ) {
        self.title = title
        self.subtitle = subtitle
        self.style = style
        self.leading = AnyView(leading())
        self.trailing = nil
    }

    init<Trailing: View>(
        title: String,
        subtitle: String? = nil,
        style: ParadoxNavigationBarStyle = .regular,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.title = title
        self.subtitle = subtitle
        self.style = style
        self.leading = nil
        self.trailing = AnyView(trailing())
    }

    init<Leading: View, Trailing: View>(
        title: String,
        subtitle: String? = nil,
        style: ParadoxNavigationBarStyle = .regular,
        @ViewBuilder leading: () -> Leading,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.title = title
        self.subtitle = subtitle
        self.style = style
        self.leading = AnyView(leading())
        self.trailing = AnyView(trailing())
    }

    var body: some View {
        HStack(spacing: theme.spacing.md) {
            Group {
                if let leading {
                    leading
                } else {
                    Color.clear.frame(width: 44, height: 44)
                }
            }
            .frame(minWidth: 44, alignment: .leading)

            VStack(alignment: .leading, spacing: 2) {
                if !title.isEmpty {
                    Text(title)
                        .paradoxText(style == .large ? theme.typography.titleLarge : theme.typography.headline)
                        .foregroundStyle(theme.color.text.primary)
                        .lineLimit(1)
                }

                if let subtitle {
                    Text(subtitle)
                        .paradoxText(theme.typography.caption)
                        .foregroundStyle(theme.color.text.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: theme.spacing.md)

            Group {
                if let trailing {
                    trailing
                } else {
                    Color.clear.frame(width: 44, height: 44)
                }
            }
            .frame(minWidth: 44, alignment: .trailing)
        }
        .padding(.horizontal, theme.spacing.xl)
        .frame(height: style == .large ? 88 : 56)
        .background(theme.color.background.primary)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(theme.color.border.subtle)
                .frame(height: 1)
        }
    }
}

struct ParadoxTabBarItem<Tag: Hashable>: Hashable {
    let tag: Tag
    let systemImage: String
    let title: String
}

struct ParadoxTabBar<Tag: Hashable>: View {
    @Environment(\.paradoxTheme) private var theme
    @Binding private var selection: Tag
    private let items: [ParadoxTabBarItem<Tag>]

    init(selection: Binding<Tag>, items: [ParadoxTabBarItem<Tag>]) {
        self._selection = selection
        self.items = items
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items, id: \.self) { item in
                Button {
                    selection = item.tag
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: item.systemImage)
                            .font(.system(size: 18, weight: .semibold))
                        Text(item.title)
                            .paradoxText(theme.typography.micro)
                    }
                    .foregroundStyle(selection == item.tag ? theme.color.accent.primary : theme.color.text.tertiary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, theme.spacing.md)
        .padding(.top, theme.spacing.xs)
        .padding(.bottom, theme.spacing.lg)
        .background(.ultraThinMaterial)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(theme.color.border.subtle)
                .frame(height: 1)
        }
    }
}

struct ParadoxSearchBar: View {
    @Environment(\.paradoxTheme) private var theme
    @Binding private var text: String
    private let placeholder: String

    init(text: Binding<String>, placeholder: String) {
        self._text = text
        self.placeholder = placeholder
    }

    var body: some View {
        HStack(spacing: theme.spacing.sm) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(theme.color.text.tertiary)
            TextField(placeholder, text: $text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(theme.color.text.tertiary)
                }
                .buttonStyle(.plain)
            }
        }
        .paradoxText(theme.typography.body)
        .padding(.horizontal, theme.spacing.md)
        .frame(height: 44)
        .background(theme.color.surface.secondary, in: RoundedRectangle(cornerRadius: theme.radius.md))
    }
}

struct ParadoxSegment<Tag: Hashable>: Hashable {
    let tag: Tag
    let label: String
}

struct ParadoxSegmentedControl<Tag: Hashable>: View {
    @Environment(\.paradoxTheme) private var theme
    @Binding private var selection: Tag
    private let segments: [ParadoxSegment<Tag>]

    init(selection: Binding<Tag>, segments: [ParadoxSegment<Tag>]) {
        self._selection = selection
        self.segments = segments
    }

    var body: some View {
        HStack(spacing: 2) {
            ForEach(segments, id: \.self) { segment in
                Button {
                    selection = segment.tag
                } label: {
                    Text(segment.label)
                        .paradoxText(theme.typography.label)
                        .foregroundStyle(selection == segment.tag ? theme.color.text.primary : theme.color.text.secondary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 34)
                        .background {
                            if selection == segment.tag {
                                RoundedRectangle(cornerRadius: theme.radius.sm)
                                    .fill(theme.color.surface.raised)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(theme.color.surface.secondary, in: RoundedRectangle(cornerRadius: theme.radius.md))
    }
}

enum ParadoxBadgeVariant {
    case `default`
    case accent
    case neutral
    case success
}

struct ParadoxBadge: View {
    @Environment(\.paradoxTheme) private var theme
    private let text: String
    private let variant: ParadoxBadgeVariant

    init(_ text: String, variant: ParadoxBadgeVariant = .default) {
        self.text = text
        self.variant = variant
    }

    var body: some View {
        Text(text)
            .paradoxText(theme.typography.caption)
            .foregroundStyle(foreground)
            .padding(.horizontal, theme.spacing.sm)
            .padding(.vertical, theme.spacing.xs)
            .background(background, in: Capsule())
    }

    private var background: Color {
        switch variant {
        case .default: return theme.color.surface.secondary
        case .accent: return theme.color.accent.primarySubtle
        case .neutral: return theme.color.surface.secondary
        case .success: return theme.color.status.success.opacity(0.16)
        }
    }

    private var foreground: Color {
        switch variant {
        case .default: return theme.color.text.secondary
        case .accent: return theme.color.accent.primary
        case .neutral: return theme.color.text.secondary
        case .success: return theme.color.status.success
        }
    }
}

struct ParadoxAvatar: View {
    @Environment(\.paradoxTheme) private var theme
    @Environment(\.controlSize) private var controlSize

    private let url: URL?
    private let fallback: String

    init(url: URL?, fallback: String) {
        self.url = url
        self.fallback = fallback
    }

    var body: some View {
        ZStack {
            Circle().fill(theme.color.accent.primarySubtle)

            if let url {
                AsyncImage(url: url) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    ProgressView().tint(theme.color.accent.primary)
                }
            } else {
                Text(fallback)
                    .paradoxText(theme.typography.headline)
                    .foregroundStyle(theme.color.accent.primary)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }

    private var size: CGFloat {
        switch controlSize {
        case .mini: return 28
        case .small: return 36
        case .regular: return 44
        case .large: return 60
        case .extraLarge: return 84
        @unknown default: return 44
        }
    }
}
