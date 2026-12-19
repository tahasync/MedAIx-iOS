import SwiftUI

public struct AppCard<Content: View>: View {
    @Environment(\.appPalette) private var palette

    private let depth: ClayDepth
    private let accent: ClayAccentKind?
    private let fill: Color?
    private let padding: CGFloat
    private let action: (() -> Void)?
    private let content: Content

    public init(
        depth: ClayDepth = .calm,
        accent: ClayAccentKind? = nil,
        fill: Color? = nil,
        padding: CGFloat = AppSpace.cardPadding,
        action: (() -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.depth = depth
        self.accent = accent
        self.fill = fill
        self.padding = padding
        self.action = action
        self.content = content()
    }

    public var body: some View {
        let resolvedFill = fill ?? accent.map { palette.accent($0).tint }
        let cardView = ClaySurface(depth: depth, radius: AppRadius.card, fill: resolvedFill) {
            content
                .padding(padding)
                .frame(maxWidth: .infinity, alignment: .leading)
        }

        if let action {
            Button {
                AppHaptics.shared.light()
                action()
            } label: {
                cardView
            }
            .buttonStyle(PressableButtonStyle())
        } else {
            cardView
        }
    }
}

public struct CardTag: View {
    @Environment(\.appPalette) private var palette

    private let systemImage: String
    private let text: String
    private let color: Color?

    public init(systemImage: String, text: String, color: Color? = nil) {
        self.systemImage = systemImage
        self.text = text
        self.color = color
    }

    public var body: some View {
        HStack(spacing: AppSpace.sm) {
            Image(systemName: systemImage)
                .font(.system(size: AppSize.iconSmall, weight: .semibold))
            Text(text)
                .font(AppTypography.smallSemibold)
        }
        .foregroundStyle(color ?? palette.ai)
    }
}

public struct AiInsightCard: View {
    @Environment(\.appPalette) private var palette

    private let title: String
    private let bodyText: String
    private let actionLabel: String?
    private let busy: Bool
    private let onInfo: (() -> Void)?
    private let onAction: (() -> Void)?

    public init(
        title: String,
        bodyText: String,
        actionLabel: String? = nil,
        busy: Bool = false,
        onInfo: (() -> Void)? = nil,
        onAction: (() -> Void)? = nil
    ) {
        self.title = title
        self.bodyText = bodyText
        self.actionLabel = actionLabel
        self.busy = busy
        self.onInfo = onInfo
        self.onAction = onAction
    }

    public var body: some View {
        AiSurface {
            VStack(alignment: .leading, spacing: AppSpace.md) {
                HStack {
                    CardTag(systemImage: "sparkles", text: "Automated insight", color: palette.ai)
                    Spacer()
                    if let onInfo {
                        Button(action: onInfo) {
                            Image(systemName: "info.circle")
                                .font(.system(size: 18))
                                .foregroundStyle(palette.ai)
                                .frame(width: 36, height: 36)
                        }
                        .accessibilityLabel("About automated insights")
                    }
                }

                Text(title)
                    .font(AppTypography.h2)
                    .foregroundStyle(palette.text)

                Text(bodyText)
                    .font(AppTypography.body)
                    .foregroundStyle(palette.muted)
                    .fixedSize(horizontal: false, vertical: true)

                if let actionLabel, let onAction {
                    AiBusyAction(busy: busy) {
                        PrimaryButton(actionLabel, compact: true, isLoading: busy, action: onAction)
                    }
                    .padding(.top, AppSpace.xs)
                }
            }
        }
    }
}

public struct IconTile: View {
    @Environment(\.appPalette) private var palette

    private let systemImage: String
    private let accent: ClayAccentKind?
    private let size: CGFloat
    private let iconSize: CGFloat

    public init(
        systemImage: String,
        accent: ClayAccentKind? = nil,
        size: CGFloat = AppSize.iconTile,
        iconSize: CGFloat = AppSize.iconTileIcon
    ) {
        self.systemImage = systemImage
        self.accent = accent
        self.size = size
        self.iconSize = iconSize
    }

    public var body: some View {
        let fill = accent.map { palette.accent($0).tint } ?? palette.surface2
        let tint = accent.map { palette.accent($0).ink } ?? palette.text

        ClaySurface(depth: .calm, radius: size > 50 ? AppRadius.emptyIcon : AppRadius.iconTile, fill: fill) {
            Image(systemName: systemImage)
                .font(.system(size: iconSize, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: size, height: size)
        }
    }
}

public struct TileButton: View {
    @Environment(\.appPalette) private var palette

    private let systemImage: String
    private let label: String
    private let accent: ClayAccentKind?
    private let action: () -> Void

    public init(
        systemImage: String,
        label: String,
        accent: ClayAccentKind? = nil,
        action: @escaping () -> Void
    ) {
        self.systemImage = systemImage
        self.label = label
        self.accent = accent
        self.action = action
    }

    public var body: some View {
        let fill = accent.map { palette.accent($0).tint }
        let tint = accent.map { palette.accent($0).ink } ?? palette.primary

        Button {
            AppHaptics.shared.light()
            action()
        } label: {
            ClaySurface(depth: .raised, radius: AppRadius.tile, fill: fill) {
                VStack(alignment: .leading, spacing: AppSpace.lg) {
                    Image(systemName: systemImage)
                        .font(.system(size: AppSize.iconTileLarge, weight: .semibold))
                        .foregroundStyle(tint)

                    Spacer(minLength: 0)

                    Text(label)
                        .font(AppTypography.bodySemibold)
                        .foregroundStyle(palette.text)
                        .multilineTextAlignment(.leading)
                }
                .padding(14)
                .frame(maxWidth: .infinity, minHeight: AppSize.tile, alignment: .topLeading)
            }
        }
        .buttonStyle(PressableButtonStyle())
    }
}

public struct SummaryRow: View {
    @Environment(\.appPalette) private var palette

    private let systemImage: String
    private let title: String
    private let subtitle: String
    private let accent: ClayAccentKind?
    private let action: () -> Void

    public init(
        systemImage: String,
        title: String,
        subtitle: String,
        accent: ClayAccentKind? = nil,
        action: @escaping () -> Void
    ) {
        self.systemImage = systemImage
        self.title = title
        self.subtitle = subtitle
        self.accent = accent
        self.action = action
    }

    public var body: some View {
        AppCard(depth: .calm, padding: AppSpace.xl, action: action) {
            HStack(spacing: AppSpace.lg) {
                IconTile(systemImage: systemImage, accent: accent)
                VStack(alignment: .leading, spacing: AppSpace.xxs) {
                    Text(title)
                        .font(AppTypography.bodySemibold)
                        .foregroundStyle(palette.text)
                    Text(subtitle)
                        .font(AppTypography.small)
                        .foregroundStyle(palette.muted)
                        .lineLimit(2)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(palette.muted)
            }
        }
    }
}

public struct ListRow<Trailing: View>: View {
    @Environment(\.appPalette) private var palette

    private let systemImage: String?
    private let title: String
    private let subtitle: String?
    private let destructive: Bool
    private let showDivider: Bool
    private let action: (() -> Void)?
    private let trailing: Trailing

    public init(
        systemImage: String? = nil,
        title: String,
        subtitle: String? = nil,
        destructive: Bool = false,
        showDivider: Bool = true,
        action: (() -> Void)? = nil,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.systemImage = systemImage
        self.title = title
        self.subtitle = subtitle
        self.destructive = destructive
        self.showDivider = showDivider
        self.action = action
        self.trailing = trailing()
    }

    public var body: some View {
        VStack(spacing: 0) {
            Group {
                if let action {
                    Button {
                        AppHaptics.shared.light()
                        action()
                    } label: {
                        rowContent
                    }
                    .buttonStyle(.plain)
                } else {
                    rowContent
                }
            }
            if showDivider {
                Rectangle()
                    .fill(palette.hairline)
                    .frame(height: 1)
            }
        }
    }

    private var rowContent: some View {
        HStack(spacing: AppSpace.lg) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: AppSize.icon, weight: .medium))
                    .foregroundStyle(destructive ? palette.error : palette.text)
                    .frame(width: 28)
            }

            VStack(alignment: .leading, spacing: AppSpace.xxs) {
                Text(title)
                    .font(AppTypography.bodyMedium)
                    .foregroundStyle(destructive ? palette.error : palette.text)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(AppTypography.small)
                        .foregroundStyle(palette.muted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            trailing
        }
        .padding(.vertical, AppSpace.lg)
        .frame(minHeight: AppSize.button)
        .contentShape(Rectangle())
    }
}

public extension ListRow where Trailing == Image {
    init(
        systemImage: String? = nil,
        title: String,
        subtitle: String? = nil,
        destructive: Bool = false,
        showDivider: Bool = true,
        action: @escaping () -> Void
    ) {
        self.init(
            systemImage: systemImage,
            title: title,
            subtitle: subtitle,
            destructive: destructive,
            showDivider: showDivider,
            action: action
        ) {
            Image(systemName: "chevron.right")
        }
    }
}
