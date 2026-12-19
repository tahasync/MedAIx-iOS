import SwiftUI

public struct BentoRow<Leading: View, Trailing: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let leading: Leading
    private let trailing: Trailing

    public init(
        @ViewBuilder leading: () -> Leading,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.leading = leading()
        self.trailing = trailing()
    }

    private var shouldCollapse: Bool {
        dynamicTypeSize >= .accessibility1
    }

    public var body: some View {
        if shouldCollapse {
            VStack(spacing: AppSpace.gridGap) {
                leading
                trailing
            }
        } else {
            HStack(alignment: .top, spacing: AppSpace.gridGap) {
                leading.frame(maxWidth: .infinity, alignment: .leading)
                trailing.frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

public struct BentoTile<Content: View>: View {
    @Environment(\.appPalette) private var palette

    private let depth: ClayDepth
    private let accent: ClayAccentKind?
    private let automated: Bool
    private let minHeight: CGFloat
    private let action: (() -> Void)?
    private let content: Content

    public init(
        depth: ClayDepth = .calm,
        accent: ClayAccentKind? = nil,
        automated: Bool = false,
        minHeight: CGFloat = 96,
        action: (() -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.depth = depth
        self.accent = accent
        self.automated = automated
        self.minHeight = minHeight
        self.action = action
        self.content = content()
    }

    public var body: some View {
        Group {
            if let action {
                Button(action: {
                    AppHaptics.shared.light()
                    action()
                }) {
                    tileSurface
                }
                .buttonStyle(PressableButtonStyle())
            } else {
                tileSurface
            }
        }
    }

    @ViewBuilder
    private var tileSurface: some View {
        if automated {
            AiSurface(radius: AppRadius.tile, padding: AppSpace.xl) {
                content
                    .frame(maxWidth: .infinity, minHeight: minHeight - 32, alignment: .topLeading)
            }
        } else {
            let fill = accent.map { palette.accent($0).tint }
            ClaySurface(depth: depth, radius: AppRadius.tile, fill: fill) {
                content
                    .padding(AppSpace.xl)
                    .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .topLeading)
            }
        }
    }
}
