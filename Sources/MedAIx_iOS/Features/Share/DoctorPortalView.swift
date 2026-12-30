import SwiftUI

public struct DoctorPortalView: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let code: String
    private let container: AppContainer

    @State private var portal: DoctorPortalViewData?
    @State private var reports: [LabReport] = []
    @State private var meds: [Medicine] = []
    @State private var isLoading = true

    public init(code: String, container: AppContainer) {
        self.code = code
        self.container = container
    }

    public var body: some View {
        AppScreen(insetForNav: false) {
            ScreenHeader(
                title: "Doctor portal",
                subtitle: "Read-only view · \(code)",
                onBack: { dismiss() }
            )

            if isLoading {
                SkeletonCard()
            } else if let portal {
                VStack(alignment: .leading, spacing: AppSpace.cardGap) {
                    AppCard(depth: .raised) {
                        VStack(alignment: .leading, spacing: AppSpace.sm) {
                            Text(portal.patientName)
                                .font(AppTypography.h2)
                                .foregroundStyle(palette.text)
                            Text(portal.summary)
                                .font(AppTypography.body)
                                .foregroundStyle(palette.muted)
                            ShareCountdownView(expiresAt: portal.expiresAt)
                        }
                    }

                    SectionTitle("Active medications")
                    AppCard(depth: .calm, padding: AppSpace.lg) {
                        if meds.filter({ !$0.isArchived }).isEmpty {
                            Text("No active medications listed.")
                                .font(AppTypography.small)
                                .foregroundStyle(palette.muted)
                        } else {
                            VStack(spacing: 0) {
                                let active = meds.filter { !$0.isArchived }
                                ForEach(Array(active.enumerated()), id: \.element.id) { idx, med in
                                    ListRow(
                                        systemImage: "pills.fill",
                                        title: med.displayTitle,
                                        subtitle: med.frequency,
                                        showDivider: idx < active.count - 1
                                    ) { EmptyView() }
                                }
                            }
                        }
                    }

                    SectionTitle("Recent lab reports")
                    AppCard(depth: .calm, padding: AppSpace.lg) {
                        if reports.isEmpty {
                            Text("No lab reports uploaded.")
                                .font(AppTypography.small)
                                .foregroundStyle(palette.muted)
                        } else {
                            VStack(spacing: 0) {
                                ForEach(Array(reports.prefix(5).enumerated()), id: \.element.id) { idx, report in
                                    ListRow(
                                        systemImage: "doc.text.fill",
                                        title: report.title,
                                        subtitle: report.dateLabel,
                                        showDivider: idx < min(reports.count, 5) - 1
                                    ) {
                                        StatusLabel(status: report.status, text: report.statusText)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            AppDisclaimer()
        }
        .navigationBarBackButtonHidden(true)
        .task {
            isLoading = true
            defer { isLoading = false }
            portal = try? await container.shareRepository.portalView(code: code)
            reports = (try? await container.reportsRepository.listReports()) ?? []
            meds = (try? await container.medsRepository.list()) ?? []
        }
    }
}
