import SwiftUI

public struct AppScreen<Content: View>: View {
    @Environment(\.appPalette) private var palette

    private let insetForNav: Bool
    private let onRefresh: (@Sendable () async -> Void)?
    private let content: Content

    public init(
        insetForNav: Bool = true,
        onRefresh: (@Sendable () async -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.insetForNav = insetForNav
        self.onRefresh = onRefresh
        self.content = content()
    }

    public var body: some View {
        ZStack {
            palette.background.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    content
                }
                .padding(.horizontal, AppSpace.screen)
                .padding(.top, AppSpace.md)
                .padding(.bottom, insetForNav ? AppSize.navClearance : AppSpace.xxxl)
                .frame(maxWidth: AppSpace.contentMaxWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .modifier(OptionalRefreshModifier(onRefresh: onRefresh))
        }
    }
}

private struct OptionalRefreshModifier: ViewModifier {
    let onRefresh: (@Sendable () async -> Void)?

    func body(content: Content) -> some View {
        if let onRefresh {
            content.refreshable {
                AppHaptics.shared.light()
                await onRefresh()
            }
        } else {
            content
        }
    }
}

public struct ScreenHeader<Trailing: View>: View {
    @Environment(\.appPalette) private var palette

    private let title: String
    private let subtitle: String?
    private let onBack: (() -> Void)?
    private let trailing: Trailing

    public init(
        title: String,
        subtitle: String? = nil,
        onBack: (() -> Void)? = nil,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.title = title
        self.subtitle = subtitle
        self.onBack = onBack
        self.trailing = trailing()
    }

    public var body: some View {
        HStack(alignment: .center, spacing: AppSpace.lg) {
            if let onBack {
                AppIconButton(systemImage: "chevron.left", accessibilityLabel: "Back", action: onBack)
            }

            VStack(alignment: .leading, spacing: AppSpace.xxs) {
                Text(title)
                    .font(AppTypography.h1)
                    .foregroundStyle(palette.text)
                    .tracking(-0.4)
                    .lineSpacing(4)

                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(AppTypography.small)
                        .foregroundStyle(palette.muted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            trailing
        }
        .padding(.bottom, AppSpace.headerGap)
    }
}

public extension ScreenHeader where Trailing == EmptyView {
    init(title: String, subtitle: String? = nil, onBack: (() -> Void)? = nil) {
        self.init(title: title, subtitle: subtitle, onBack: onBack) {
            EmptyView()
        }
    }
}

public struct SectionTitle: View {
    @Environment(\.appPalette) private var palette

    private let title: String
    private let first: Bool

    public init(_ title: String, first: Bool = false) {
        self.title = title
        self.first = first
    }

    public var body: some View {
        Text(title)
            .font(AppTypography.h3)
            .foregroundStyle(palette.text)
            .padding(.top, first ? 0 : AppSpace.sectionTop)
            .padding(.bottom, AppSpace.sectionBottom)
            .accessibilityAddTraits(.isHeader)
    }
}

public struct AppDisclaimer: View {
    @Environment(\.appPalette) private var palette

    public init() {}

    public var body: some View {
        Text("MedAIx explains reports; it is not a diagnosis.")
            .font(AppTypography.small)
            .foregroundStyle(palette.muted)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.top, AppSpace.xl)
    }
}
