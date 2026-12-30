import SwiftUI

public struct UpdatePromptView: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.openURL) private var openURL
    @Environment(\.dismiss) private var dismiss

    private let installed: ReleaseVersion
    private let update: UpdateInfo
    private let onRemindLater: () -> Void

    public init(
        installed: ReleaseVersion,
        update: UpdateInfo,
        onRemindLater: @escaping () -> Void = {}
    ) {
        self.installed = installed
        self.update = update
        self.onRemindLater = onRemindLater
    }

    public var body: some View {
        NavigationStack {
            AppScreen(insetForNav: false) {
                ScreenHeader(
                    title: "Update available",
                    subtitle: "A newer version of MedAIx iOS is ready"
                )

                AppCard(depth: .raised) {
                    VStack(alignment: .leading, spacing: AppSpace.lg) {
                        HStack(spacing: AppSpace.sm) {
                            IconTile(systemImage: "arrow.down.circle.fill")
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Installed \(installed.label)")
                                    .font(AppTypography.small)
                                    .foregroundStyle(palette.muted)
                                Text("Latest \(update.versionLabel)")
                                    .font(AppTypography.h3)
                                    .foregroundStyle(palette.primary)
                            }
                        }

                        if !update.body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            VStack(alignment: .leading, spacing: AppSpace.xs) {
                                Text("Release notes")
                                    .font(AppTypography.smallSemibold)
                                    .foregroundStyle(palette.text)
                                Text(formattedNotes(update.body))
                                    .font(AppTypography.body)
                                    .foregroundStyle(palette.muted)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }

                        PrimaryButton("Update now", systemImage: "arrow.up.right.square") {
                            if let url = update.downloadURL {
                                openURL(url)
                            }
                            onRemindLater()
                            dismiss()
                        }

                        GhostButton("Remind me later") {
                            onRemindLater()
                            dismiss()
                        }
                    }
                }
            }
        }
    }

    private func formattedNotes(_ raw: String) -> String {
        raw
            .replacingOccurrences(of: "### ", with: "")
            .replacingOccurrences(of: "## ", with: "")
            .replacingOccurrences(of: "# ", with: "")
            .replacingOccurrences(of: "**", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
