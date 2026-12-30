import SwiftUI

/// Dedicated banner view supporting offline, retrying, session, update, and API alerts
/// with optional action button and dismiss button (mirrors `core/widgets/app_banner.dart`).
public struct StatusBannerView: View {
    @Environment(\.appPalette) private var palette

    private let banner: AppBannerMessage
    private let actionLabel: String?
    private let onAction: (() -> Void)?
    private let onDismiss: (() -> Void)?

    public init(
        banner: AppBannerMessage,
        actionLabel: String? = nil,
        onAction: (() -> Void)? = nil,
        onDismiss: (() -> Void)? = nil
    ) {
        self.banner = banner
        self.actionLabel = actionLabel
        self.onAction = onAction
        self.onDismiss = onDismiss
    }

    private var iconName: String {
        switch banner.kind {
        case .offline: "wifi.slash"
        case .retrying: "arrow.triangle.2.circlepath"
        case .info: "info.circle.fill"
        }
    }

    private var fillColor: Color {
        switch banner.kind {
        case .offline, .retrying: palette.warnTint
        case .info: palette.surface2
        }
    }

    private var tintColor: Color {
        banner.kind == .info ? palette.primary : palette.warn
    }

    public var body: some View {
        ClaySurface(depth: .calm, radius: AppRadius.banner, fill: fillColor) {
            HStack(alignment: .center, spacing: AppSpace.md) {
                Image(systemName: iconName)
                    .font(.system(size: AppSize.iconSmall, weight: .semibold))
                    .foregroundStyle(tintColor)

                Text(banner.text)
                    .font(AppTypography.smallSemibold)
                    .foregroundStyle(palette.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if let actionLabel, let onAction {
                    Button(action: onAction) {
                        Text(actionLabel)
                            .font(AppTypography.smallSemibold)
                            .foregroundStyle(tintColor)
                    }
                    .buttonStyle(.plain)
                }

                if let onDismiss {
                    Button(action: onDismiss) {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(palette.muted)
                            .frame(width: 28, height: 28)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Dismiss banner")
                }
            }
            .padding(.horizontal, AppSpace.xl)
            .padding(.vertical, AppSpace.lg)
            .frame(minHeight: AppSize.button)
        }
        .padding(.horizontal, AppSpace.screen)
        .padding(.top, AppSpace.sm)
        .accessibilityElement(children: .combine)
    }
}
