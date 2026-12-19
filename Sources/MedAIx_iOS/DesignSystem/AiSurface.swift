import SwiftUI

public struct AiSurface<Content: View>: View {
    @Environment(\.appPalette) private var palette

    private let radius: CGFloat
    private let padding: CGFloat
    private let content: Content

    public init(
        radius: CGFloat = AppRadius.card,
        padding: CGFloat = AppSpace.card,
        @ViewBuilder content: () -> Content
    ) {
        self.radius = radius
        self.padding = padding
        self.content = content()
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(shape.fill(palette.aiTint))
            .overlay(shape.strokeBorder(palette.ai, lineWidth: 1.5))
    }
}

public struct AiBusyAction<Content: View>: View {
    @Environment(\.appPalette) private var palette
    private let busy: Bool
    private let content: Content

    public init(busy: Bool, @ViewBuilder content: () -> Content) {
        self.busy = busy
        self.content = content()
    }

    public var body: some View {
        content
            .shadow(
                color: (busy && palette.isDark) ? palette.aiGlow : .clear,
                radius: (busy && palette.isDark) ? 16 : 0
            )
    }
}
