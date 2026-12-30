import SwiftUI

public struct ShareCountdownView: View {
    @Environment(\.appPalette) private var palette
    private let expiresAt: Date

    public init(expiresAt: Date) {
        self.expiresAt = expiresAt
    }

    public var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let remaining = max(0, expiresAt.timeIntervalSince(context.date))
            let formatted = ShareSession.formatCountdown(remaining)
            HStack(spacing: AppSpace.sm) {
                Image(systemName: remaining > 0 ? "clock.fill" : "exclamationmark.circle.fill")
                    .font(.system(size: 14, weight: .semibold))
                Text(remaining > 0 ? "Expires in \(formatted)" : "Expired")
                    .font(AppTypography.smallSemibold)
                    .monospacedDigit()
            }
            .foregroundStyle(remaining > 0 ? palette.primary : palette.error)
        }
    }
}
