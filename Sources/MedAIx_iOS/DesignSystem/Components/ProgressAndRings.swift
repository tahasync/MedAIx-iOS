import SwiftUI

public struct ScoreRing: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let progress: Double
    private let size: CGFloat
    private let lineWidth: CGFloat
    private let tint: Color?
    private let centerText: String?

    public init(
        progress: Double,
        size: CGFloat = AppSize.ring,
        lineWidth: CGFloat = AppSize.ringStroke,
        tint: Color? = nil,
        centerText: String? = nil
    ) {
        self.progress = max(0, min(1, progress))
        self.size = size
        self.lineWidth = lineWidth
        self.tint = tint
        self.centerText = centerText
    }

    public var body: some View {
        ZStack {
            Circle()
                .stroke(palette.surface2, lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    tint ?? palette.primary,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(AppMotion.animation(AppMotion.slow, reduceMotion: reduceMotion), value: progress)

            if let centerText {
                Text(centerText)
                    .font(size >= 88 ? AppTypography.h1 : AppTypography.h3)
                    .foregroundStyle(palette.text)
            }
        }
        .frame(width: size, height: size)
    }
}

public struct ProgressBar: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let progress: Double
    private let tint: Color?

    public init(progress: Double, tint: Color? = nil) {
        self.progress = max(0, min(1, progress))
        self.tint = tint
    }

    public var body: some View {
        GeometryReader { geo in
            let width = max(0, geo.size.width * progress)
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: AppRadius.bar, style: .continuous)
                    .fill(palette.surface2)

                RoundedRectangle(cornerRadius: AppRadius.bar, style: .continuous)
                    .fill(tint ?? palette.primary)
                    .frame(width: width)
                    .animation(AppMotion.animation(AppMotion.slow, reduceMotion: reduceMotion), value: progress)
            }
        }
        .frame(height: AppSize.progressBar)
    }
}
