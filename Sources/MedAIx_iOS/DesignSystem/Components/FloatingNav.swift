import SwiftUI

public enum AppTab: String, CaseIterable, Identifiable, Sendable {
    case home
    case reports
    case wellness
    case settings

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .home: "Home"
        case .reports: "Reports"
        case .wellness: "Wellness"
        case .settings: "More"
        }
    }

    public var systemImage: String {
        switch self {
        case .home: "house"
        case .reports: "doc.text"
        case .wellness: "heart"
        case .settings: "ellipsis.circle"
        }
    }

    public var selectedSystemImage: String {
        switch self {
        case .home: "house.fill"
        case .reports: "doc.text.fill"
        case .wellness: "heart.fill"
        case .settings: "ellipsis.circle.fill"
        }
    }
}

public struct FloatingNav: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Binding private var selectedTab: AppTab
    private let onReselect: (AppTab) -> Void

    public init(selectedTab: Binding<AppTab>, onReselect: @escaping (AppTab) -> Void = { _ in }) {
        self._selectedTab = selectedTab
        self.onReselect = onReselect
    }

    public var body: some View {
        ClaySurface(
            depth: .raised,
            radius: AppRadius.nav,
            fill: palette.surface2,
            borderColor: palette.isDark ? palette.hairline : nil,
            borderWidth: 1
        ) {
            HStack(spacing: 0) {
                ForEach(AppTab.allCases) { tab in
                    let isSelected = selectedTab == tab
                    Button {
                        AppHaptics.shared.selection()
                        if isSelected {
                            onReselect(tab)
                        } else {
                            withAnimation(AppMotion.animation(AppMotion.fast, reduceMotion: reduceMotion)) {
                                selectedTab = tab
                            }
                        }
                    } label: {
                        VStack(spacing: AppSize.navIndicatorGap) {
                            ZStack {
                                if isSelected {
                                    Capsule(style: .continuous)
                                        .fill(palette.primary)
                                        .frame(width: AppSize.navIndicatorWidth, height: AppSize.navIndicatorHeight)
                                }
                                Image(systemName: isSelected ? tab.selectedSystemImage : tab.systemImage)
                                    .font(.system(size: AppSize.icon, weight: .semibold))
                                    .foregroundStyle(isSelected ? palette.onPrimary : palette.muted)
                            }
                            .frame(height: AppSize.navIndicatorHeight)

                            Text(tab.title)
                                .font(isSelected ? AppTypography.navLabelSelected : AppTypography.navLabel)
                                .foregroundStyle(isSelected ? palette.text : palette.muted)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(tab.title)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            .padding(.horizontal, AppSize.navPaddingX)
            .frame(height: AppSize.navHeight)
        }
        .padding(.horizontal, AppSize.navInset)
        .padding(.bottom, AppSize.navInset)
        .frame(maxWidth: AppSpace.contentMaxWidth)
    }
}
