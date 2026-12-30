import SwiftUI

/// Latency hint for OCR/AI operations (mirrors `core/widgets/slow_operation_hint.dart`).
/// Reveals a calm status card after `hintAfterSeconds` and a Retry button after `retryAfterSeconds`.
public struct SlowOperationHintView: View {
    @Environment(\.appPalette) private var palette

    private let title: String
    private let message: String
    private let hintAfterSeconds: Int
    private let retryAfterSeconds: Int
    private let onRetry: (() -> Void)?

    @State private var elapsedSeconds = 0

    public init(
        title: String = "Waking up MedAIx…",
        message: String = "The server can take a few seconds to wake up after sitting idle. Your data is safe.",
        hintAfterSeconds: Int = 8,
        retryAfterSeconds: Int = 25,
        onRetry: (() -> Void)? = nil
    ) {
        self.title = title
        self.message = message
        self.hintAfterSeconds = hintAfterSeconds
        self.retryAfterSeconds = retryAfterSeconds
        self.onRetry = onRetry
    }

    public var body: some View {
        Group {
            if elapsedSeconds >= hintAfterSeconds {
                AppCard(depth: .calm) {
                    VStack(alignment: .leading, spacing: AppSpace.md) {
                        HStack(spacing: AppSpace.md) {
                            ProgressView().tint(palette.primary)
                            Text(title)
                                .font(AppTypography.bodySemibold)
                                .foregroundStyle(palette.text)
                        }
                        Text(message)
                            .font(AppTypography.small)
                            .foregroundStyle(palette.muted)
                            .fixedSize(horizontal: false, vertical: true)
                        if elapsedSeconds >= retryAfterSeconds, let onRetry {
                            GhostButton("Try again", compact: true, action: onRetry)
                        }
                    }
                }
            }
        }
        .task {
            while !Task.isCancelled && elapsedSeconds <= retryAfterSeconds {
                try? await Task.sleep(for: .seconds(1))
                elapsedSeconds += 1
            }
        }
    }
}
