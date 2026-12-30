import CoreImage.CIFilterBuiltins
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

public struct ShareView: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let container: AppContainer

    @State private var session: ShareSession?
    @State private var selectedMinutes = 30
    @State private var isBusy = false

    private let durations = [15, 30, 60]

    public init(container: AppContainer) {
        self.container = container
    }

    public var body: some View {
        AppScreen(insetForNav: false) {
            ScreenHeader(
                title: "Share with doctor",
                subtitle: "Time-limited read-only access",
                onBack: { dismiss() }
            )

            if let session, !session.isExpired() {
                activeSessionCard(session)
            } else {
                createSessionCard
            }

            AppDisclaimer()
        }
        .navigationBarBackButtonHidden(true)
        .task {
            session = try? await container.shareRepository.active()
        }
    }

    private var createSessionCard: some View {
        AppCard(depth: .raised) {
            VStack(alignment: .leading, spacing: AppSpace.lg) {
                IconTile(systemImage: "qrcode", size: 56, iconSize: 26)
                Text("Generate a temporary code")
                    .font(AppTypography.h2)
                    .foregroundStyle(palette.text)
                Text("Share a read-only summary of your recent lab reports and active medicines. You can revoke access anytime.")
                    .font(AppTypography.body)
                    .foregroundStyle(palette.muted)

                HStack(spacing: AppSpace.chipGap) {
                    ForEach(durations, id: \.self) { min in
                        AppChip("\(min) min", selected: selectedMinutes == min) {
                            selectedMinutes = min
                        }
                    }
                }

                PrimaryButton("Create share link", systemImage: "qrcode", isLoading: isBusy) {
                    Task {
                        isBusy = true
                        defer { isBusy = false }
                        session = try? await container.shareRepository.create(minutes: selectedMinutes)
                        AppHaptics.shared.success()
                    }
                }
            }
        }
    }

    private func activeSessionCard(_ session: ShareSession) -> some View {
        VStack(spacing: AppSpace.cardGap) {
            AppCard(depth: .raised) {
                VStack(spacing: AppSpace.lg) {
                    if let qr = generateQRCode(from: session.code) {
                        qr
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .frame(width: AppSize.qr, height: AppSize.qr)
                            .padding(AppSize.qrPadding)
                            .background(RoundedRectangle(cornerRadius: AppRadius.qr, style: .continuous).fill(AppPalette.qrPaper))
                    }

                    Text(session.code)
                        .font(.system(.headline, design: .monospaced))
                        .foregroundStyle(palette.text)

                    ShareCountdownView(expiresAt: session.expiresAt)

                    ShareLink(
                        item: "MedAIx shared clinical snapshot code: \(session.code) (valid for \(session.minutes) minutes)"
                    ) {
                        ClaySurface(depth: .raised, radius: AppRadius.pill, fill: palette.primary) {
                            HStack(spacing: AppSpace.md) {
                                Image(systemName: "square.and.arrow.up")
                                Text("Share code")
                                    .font(AppTypography.button)
                            }
                            .foregroundStyle(palette.onPrimary)
                            .frame(maxWidth: .infinity, minHeight: AppSize.button)
                        }
                    }
                    .buttonStyle(PressableButtonStyle())

                    GhostButton("Preview doctor portal", systemImage: "stethoscope") {
                        container.router.push(.doctorPortal(session.code), in: .settings)
                    }

                    PrimaryButton("Revoke access now", destructive: true) {
                        Task {
                            try? await container.shareRepository.revoke()
                            self.session = nil
                            container.toast.show("Share access revoked.")
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func generateQRCode(from string: String) -> Image? {
        #if canImport(UIKit)
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"
        guard let outputImage = filter.outputImage,
              let cgImage = context.createCGImage(outputImage, from: outputImage.extent)
        else { return nil }
        return Image(uiImage: UIImage(cgImage: cgImage))
        #else
        return nil
        #endif
    }
}
