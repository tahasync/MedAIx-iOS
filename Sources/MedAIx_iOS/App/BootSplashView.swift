import SwiftUI

public struct BootSplashView: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let onFinished: () -> Void

    public init(onFinished: @escaping () -> Void) {
        self.onFinished = onFinished
    }

    public var body: some View {
        VStack(spacing: AppSpace.xxl) {
            BrandLockup(width: 220)
            ProgressView()
                .tint(palette.primary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.background.ignoresSafeArea())
        .task {
            if !reduceMotion {
                try? await Task.sleep(for: .seconds(AppMotion.splashMinimum))
            }
            onFinished()
        }
    }
}
