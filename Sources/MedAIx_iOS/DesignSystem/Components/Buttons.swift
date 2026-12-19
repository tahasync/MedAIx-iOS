import SwiftUI

public struct PressableButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(AppMotion.animation(AppMotion.fast, reduceMotion: reduceMotion), value: configuration.isPressed)
    }
}

public struct PrimaryButton: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.isEnabled) private var isEnabled

    private let title: String
    private let systemImage: String?
    private let compact: Bool
    private let isLoading: Bool
    private let destructive: Bool
    private let action: () -> Void

    public init(
        _ title: String,
        systemImage: String? = nil,
        compact: Bool = false,
        isLoading: Bool = false,
        destructive: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.compact = compact
        self.isLoading = isLoading
        self.destructive = destructive
        self.action = action
    }

    public var body: some View {
        Button {
            guard !isLoading else { return }
            AppHaptics.shared.light()
            action()
        } label: {
            ClaySurface(
                depth: .raised,
                radius: AppRadius.pill,
                fill: destructive ? palette.error : palette.primary
            ) {
                HStack(spacing: AppSpace.md) {
                    if isLoading {
                        ProgressView()
                            .tint(destructive ? Color.white : palette.onPrimary)
                            .scaleEffect(0.9)
                    } else if let systemImage {
                        Image(systemName: systemImage)
                            .font(.system(size: AppSize.iconSmall, weight: .semibold))
                    }
                    Text(title)
                        .font(AppTypography.button)
                }
                .foregroundStyle(destructive ? Color.white : palette.onPrimary)
                .padding(.horizontal, compact ? AppSpace.xl : AppSpace.xxl)
                .frame(
                    maxWidth: compact ? nil : .infinity,
                    minHeight: compact ? AppSize.buttonSmall : AppSize.button
                )
            }
        }
        .buttonStyle(PressableButtonStyle())
        .opacity(isEnabled ? 1.0 : 0.5)
        .disabled(isLoading)
    }
}

public struct GhostButton: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.isEnabled) private var isEnabled

    private let title: String
    private let systemImage: String?
    private let compact: Bool
    private let isLoading: Bool
    private let action: () -> Void

    public init(
        _ title: String,
        systemImage: String? = nil,
        compact: Bool = false,
        isLoading: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.compact = compact
        self.isLoading = isLoading
        self.action = action
    }

    public var body: some View {
        Button {
            guard !isLoading else { return }
            AppHaptics.shared.light()
            action()
        } label: {
            ClaySurface(depth: .raised, radius: AppRadius.pill, fill: palette.surface2) {
                HStack(spacing: AppSpace.md) {
                    if isLoading {
                        ProgressView()
                            .tint(palette.text)
                            .scaleEffect(0.9)
                    } else if let systemImage {
                        Image(systemName: systemImage)
                            .font(.system(size: AppSize.iconSmall, weight: .semibold))
                    }
                    Text(title)
                        .font(AppTypography.button)
                }
                .foregroundStyle(palette.text)
                .padding(.horizontal, compact ? AppSpace.xl : AppSpace.xxl)
                .frame(
                    maxWidth: compact ? nil : .infinity,
                    minHeight: compact ? AppSize.buttonSmall : AppSize.button
                )
            }
        }
        .buttonStyle(PressableButtonStyle())
        .opacity(isEnabled ? 1.0 : 0.5)
        .disabled(isLoading)
    }
}

public struct LinkButton: View {
    @Environment(\.appPalette) private var palette

    private let title: String
    private let destructive: Bool
    private let action: () -> Void

    public init(_ title: String, destructive: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.destructive = destructive
        self.action = action
    }

    public var body: some View {
        Button {
            AppHaptics.shared.light()
            action()
        } label: {
            Text(title)
                .font(AppTypography.button)
                .foregroundStyle(destructive ? palette.error : palette.text)
                .frame(minHeight: AppSize.button)
                .padding(.horizontal, AppSpace.md)
        }
        .buttonStyle(.plain)
    }
}

public struct AppIconButton: View {
    @Environment(\.appPalette) private var palette

    private let systemImage: String
    private let accessibilityLabel: String
    private let onCard: Bool
    private let action: () -> Void

    public init(
        systemImage: String,
        accessibilityLabel: String,
        onCard: Bool = false,
        action: @escaping () -> Void
    ) {
        self.systemImage = systemImage
        self.accessibilityLabel = accessibilityLabel
        self.onCard = onCard
        self.action = action
    }

    public var body: some View {
        Button {
            AppHaptics.shared.light()
            action()
        } label: {
            ClaySurface(
                depth: .raised,
                radius: AppRadius.pill,
                fill: onCard ? palette.surface2 : palette.surface
            ) {
                Image(systemName: systemImage)
                    .font(.system(size: AppSize.icon, weight: .semibold))
                    .foregroundStyle(palette.text)
                    .frame(width: AppSize.iconButton, height: AppSize.iconButton)
            }
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(accessibilityLabel)
    }
}
