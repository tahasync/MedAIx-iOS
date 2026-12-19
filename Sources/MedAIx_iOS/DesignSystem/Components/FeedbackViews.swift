import SwiftUI

public struct SkeletonBox: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let height: CGFloat
    private let width: CGFloat?
    private let radius: CGFloat

    @State private var phase: CGFloat = -1

    public init(height: CGFloat = 16, width: CGFloat? = nil, radius: CGFloat = AppRadius.skeleton) {
        self.height = height
        self.width = width
        self.radius = radius
    }

    public var body: some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(palette.surface2)
            .overlay {
                if !reduceMotion {
                    GeometryReader { geo in
                        LinearGradient(
                            colors: [
                                palette.surface2.opacity(0),
                                palette.surface.opacity(0.65),
                                palette.surface2.opacity(0),
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: geo.size.width * 0.6)
                        .offset(x: phase * geo.size.width)
                    }
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
                }
            }
            .frame(width: width, height: height)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.linear(duration: AppMotion.shimmer).repeatForever(autoreverses: false)) {
                    phase = 1.4
                }
            }
    }
}

public struct SkeletonCard: View {
    public init() {}

    public var body: some View {
        AppCard(depth: .calm) {
            VStack(alignment: .leading, spacing: AppSpace.lg) {
                SkeletonBox(height: 18, width: 160)
                SkeletonBox(height: 14)
                SkeletonBox(height: 14, width: 220)
            }
        }
    }
}

public struct EmptyStateView: View {
    @Environment(\.appPalette) private var palette

    private let systemImage: String
    private let title: String
    private let message: String
    private let primaryTitle: String?
    private let primaryAction: (() -> Void)?
    private let secondaryTitle: String?
    private let secondaryAction: (() -> Void)?

    public init(
        systemImage: String,
        title: String,
        message: String,
        primaryTitle: String? = nil,
        primaryAction: (() -> Void)? = nil,
        secondaryTitle: String? = nil,
        secondaryAction: (() -> Void)? = nil
    ) {
        self.systemImage = systemImage
        self.title = title
        self.message = message
        self.primaryTitle = primaryTitle
        self.primaryAction = primaryAction
        self.secondaryTitle = secondaryTitle
        self.secondaryAction = secondaryAction
    }

    public var body: some View {
        AppCard(depth: .raised) {
            VStack(spacing: AppSpace.lg) {
                IconTile(
                    systemImage: systemImage,
                    size: AppSize.emptyIconTile,
                    iconSize: AppSize.emptyIcon
                )

                Text(title)
                    .font(AppTypography.h2)
                    .foregroundStyle(palette.text)
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(AppTypography.body)
                    .foregroundStyle(palette.muted)
                    .multilineTextAlignment(.center)

                if let primaryTitle, let primaryAction {
                    PrimaryButton(primaryTitle, action: primaryAction)
                        .padding(.top, AppSpace.sm)
                }

                if let secondaryTitle, let secondaryAction {
                    GhostButton(secondaryTitle, action: secondaryAction)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }
}

public struct ErrorCardView: View {
    @Environment(\.appPalette) private var palette

    private let title: String
    private let message: String
    private let primaryTitle: String
    private let primaryAction: () -> Void
    private let secondaryTitle: String?
    private let secondaryAction: (() -> Void)?

    public init(
        title: String,
        message: String,
        primaryTitle: String = "Try again",
        primaryAction: @escaping () -> Void,
        secondaryTitle: String? = nil,
        secondaryAction: (() -> Void)? = nil
    ) {
        self.title = title
        self.message = message
        self.primaryTitle = primaryTitle
        self.primaryAction = primaryAction
        self.secondaryTitle = secondaryTitle
        self.secondaryAction = secondaryAction
    }

    public var body: some View {
        AppCard(depth: .raised) {
            VStack(alignment: .leading, spacing: AppSpace.lg) {
                HStack(spacing: AppSpace.md) {
                    BrandMark(size: 28)
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(palette.warn)
                }

                Text(title)
                    .font(AppTypography.h2)
                    .foregroundStyle(palette.text)

                Text(message)
                    .font(AppTypography.body)
                    .foregroundStyle(palette.muted)

                PrimaryButton(primaryTitle, action: primaryAction)

                if let secondaryTitle, let secondaryAction {
                    GhostButton(secondaryTitle, action: secondaryAction)
                }
            }
        }
        .frame(maxWidth: 420)
    }
}

public struct SlowOperationHint: View {
    @Environment(\.appPalette) private var palette

    private let onRetry: (() -> Void)?
    @State private var elapsedSeconds = 0

    public init(onRetry: (() -> Void)? = nil) {
        self.onRetry = onRetry
    }

    public var body: some View {
        Group {
            if elapsedSeconds >= 8 {
                AppCard(depth: .calm) {
                    VStack(alignment: .leading, spacing: AppSpace.md) {
                        HStack(spacing: AppSpace.md) {
                            ProgressView().tint(palette.primary)
                            Text("Waking up MedAIx…")
                                .font(AppTypography.bodySemibold)
                                .foregroundStyle(palette.text)
                        }
                        Text("The server can take a few seconds to wake up after sitting idle. Your data is safe.")
                            .font(AppTypography.small)
                            .foregroundStyle(palette.muted)
                        if elapsedSeconds >= 25, let onRetry {
                            GhostButton("Try again", compact: true, action: onRetry)
                        }
                    }
                }
            }
        }
        .task {
            while !Task.isCancelled && elapsedSeconds < 26 {
                try? await Task.sleep(for: .seconds(1))
                elapsedSeconds += 1
            }
        }
    }
}

public enum AppBannerKind: Int, Comparable, Sendable {
    case info = 0
    case retrying = 1
    case offline = 2

    public static func < (lhs: AppBannerKind, rhs: AppBannerKind) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

public struct AppBannerMessage: Equatable, Sendable {
    public let kind: AppBannerKind
    public let text: String

    public init(kind: AppBannerKind, text: String) {
        self.kind = kind
        self.text = text
    }
}

public struct AppBannerView: View {
    @Environment(\.appPalette) private var palette

    private let banner: AppBannerMessage

    public init(banner: AppBannerMessage) {
        self.banner = banner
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

    public var body: some View {
        ClaySurface(depth: .calm, radius: AppRadius.banner, fill: fillColor) {
            HStack(spacing: AppSpace.md) {
                Image(systemName: iconName)
                    .font(.system(size: AppSize.iconSmall, weight: .semibold))
                    .foregroundStyle(banner.kind == .info ? palette.text : palette.warn)
                Text(banner.text)
                    .font(AppTypography.smallSemibold)
                    .foregroundStyle(palette.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, AppSpace.xl)
            .padding(.vertical, AppSpace.lg)
            .frame(minHeight: AppSize.button)
        }
        .padding(.horizontal, AppSpace.screen)
        .padding(.top, AppSpace.sm)
    }
}

public struct ToastMessage: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let text: String
    public let actionLabel: String?

    public init(id: UUID = UUID(), text: String, actionLabel: String? = nil) {
        self.id = id
        self.text = text
        self.actionLabel = actionLabel
    }
}

public struct ToastView: View {
    @Environment(\.appPalette) private var palette

    private let toast: ToastMessage
    private let onAction: (() -> Void)?

    public init(toast: ToastMessage, onAction: (() -> Void)? = nil) {
        self.toast = toast
        self.onAction = onAction
    }

    public var body: some View {
        ClaySurface(depth: .calm, radius: AppRadius.toast, fill: palette.text) {
            HStack(spacing: AppSpace.lg) {
                Text(toast.text)
                    .font(AppTypography.smallSemibold)
                    .foregroundStyle(palette.background)
                    .lineLimit(2)

                if let actionLabel = toast.actionLabel, let onAction {
                    Button(action: onAction) {
                        Text(actionLabel)
                            .font(AppTypography.smallSemibold)
                            .foregroundStyle(palette.isDark ? palette.primary : BrandPalette.mauve)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, AppSpace.xl)
            .padding(.vertical, AppSpace.lg)
        }
        .padding(.horizontal, AppSpace.screen)
    }
}
