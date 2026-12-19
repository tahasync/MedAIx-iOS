import SwiftUI

public enum ClayDepth: Sendable {
    case flat
    case calm
    case raised
    case pressed
}

public struct ClaySurface<Content: View>: View {
    @Environment(\.appPalette) private var palette

    private let depth: ClayDepth
    private let radius: CGFloat
    private let fillOverride: Color?
    private let borderColor: Color?
    private let borderWidth: CGFloat
    private let content: Content

    public init(
        depth: ClayDepth = .calm,
        radius: CGFloat = AppRadius.card,
        fill: Color? = nil,
        borderColor: Color? = nil,
        borderWidth: CGFloat = 1,
        @ViewBuilder content: () -> Content
    ) {
        self.depth = depth
        self.radius = radius
        self.fillOverride = fill
        self.borderColor = borderColor
        self.borderWidth = borderWidth
        self.content = content()
    }

    private var baseFill: Color {
        if let fillOverride { return fillOverride }
        if palette.isDark && depth == .pressed {
            return palette.surface2
        }
        return palette.surface
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background(backgroundFill(shape: shape))
            .overlay(borderOverlay(shape: shape))
            .modifier(ClayShadowModifier(depth: depth, isDark: palette.isDark))
    }

    @ViewBuilder
    private func backgroundFill(shape: RoundedRectangle) -> some View {
        if palette.isDark || depth == .flat {
            shape.fill(baseFill)
        } else {
            shape.fill(
                LinearGradient(
                    colors: [
                        Color.lerp(baseFill, .white, t: 0.06),
                        Color.lerp(baseFill, BrandPalette.ink, t: 0.03),
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        }
    }

    @ViewBuilder
    private func borderOverlay(shape: RoundedRectangle) -> some View {
        if let borderColor {
            shape.strokeBorder(borderColor, lineWidth: borderWidth)
        } else if !palette.isDark && (depth == .calm || depth == .flat) {
            shape.strokeBorder(palette.hairline, lineWidth: 1)
        } else if palette.isDark && depth == .raised {
            shape.strokeBorder(
                LinearGradient(
                    colors: [
                        Color.blend(.white, alpha: 0.08, over: baseFill),
                        Color.clear,
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 1
            )
        }
    }
}

private struct ClayShadowModifier: ViewModifier {
    let depth: ClayDepth
    let isDark: Bool

    func body(content: Content) -> some View {
        if isDark || depth == .flat {
            content
        } else {
            switch depth {
            case .flat:
                content
            case .calm:
                content
                    .shadow(color: BrandPalette.ink.opacity(0.14), radius: 4, x: 2, y: 3)
                    .shadow(color: Color.white.opacity(0.70), radius: 3, x: -2, y: -2)
            case .raised:
                content
                    .shadow(color: BrandPalette.ink.opacity(0.18), radius: 9, x: 7, y: 9)
                    .shadow(color: Color.white.opacity(0.80), radius: 7, x: -6, y: -6)
            case .pressed:
                content
                    .shadow(color: BrandPalette.ink.opacity(0.14), radius: 3, x: 2, y: 3)
                    .shadow(color: Color.white.opacity(0.70), radius: 2.5, x: -2, y: -2)
            }
        }
    }
}
