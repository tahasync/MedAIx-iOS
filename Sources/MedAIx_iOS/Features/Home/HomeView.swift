import SwiftUI

public struct HomeView: View {
    @Environment(\.appPalette) private var palette

    private let container: AppContainer
    private let profile: PatientProfile?
    private let isFastingToday: Bool

    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var reports: [LabReport] = []
    @State private var overview: TrendOverview?
    @State private var wellness: WellnessDay?
    @State private var showAiInfoSheet = false

    public init(container: AppContainer, profile: PatientProfile?, isFastingToday: Bool = false) {
        self.container = container
        self.profile = profile
        self.isFastingToday = isFastingToday
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        default: return "Good evening"
        }
    }

    private var displayName: String {
        let trimmed = profile?.name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? "Welcome" : trimmed.components(separatedBy: " ").first ?? trimmed
    }

    public var body: some View {
        AppScreen(onRefresh: { await loadData(force: true) }) {
            ScreenHeader(title: displayName, subtitle: greeting)

            if isLoading && reports.isEmpty && wellness == nil {
                VStack(spacing: AppSpace.cardGap) {
                    SkeletonCard()
                    SkeletonCard()
                    SlowOperationHint(onRetry: { Task { await loadData(force: true) } })
                }
            } else if let errorMessage, reports.isEmpty {
                ErrorCardView(
                    title: "Couldn't load your summary",
                    message: errorMessage,
                    primaryAction: { Task { await loadData(force: true) } }
                )
            } else if reports.isEmpty {
                firstRunHero
            } else {
                dashboardBento
            }

            AppDisclaimer()
        }
        .task {
            await loadData(force: false)
        }
        .sheet(isPresented: $showAiInfoSheet) {
            NavigationStack {
                AppScreen(insetForNav: false) {
                    ScreenHeader(title: "Automated insights", subtitle: "How MedAIx highlights trends")
                    AppCard(depth: .calm) {
                        Text("MedAIx compares values across your uploaded lab reports against standard reference ranges. Automated insights are informational summaries and never replace medical advice.")
                            .font(AppTypography.body)
                            .foregroundStyle(palette.text)
                    }
                    PrimaryButton("Got it") { showAiInfoSheet = false }
                        .padding(.top, AppSpace.xl)
                }
            }
            .environment(\.appPalette, palette)
        }
    }

    private var firstRunHero: some View {
        VStack(spacing: AppSpace.cardGap) {
            EmptyStateView(
                systemImage: "doc.text.viewfinder",
                title: "Add your first lab report",
                message: "Scan or upload a report to get a calm, plain-language breakdown and track how values change over time.",
                primaryTitle: "Add a report",
                primaryAction: { container.router.openUpload() }
            )

            if let wellness {
                habitTile(wellness)
            }
        }
    }

    private var dashboardBento: some View {
        VStack(alignment: .leading, spacing: AppSpace.cardGap) {
            attentionOrInsightSection

            BentoRow {
                TileButton(systemImage: "plus.viewfinder", label: "Add a report") {
                    container.router.openUpload()
                }
            } trailing: {
                TileButton(systemImage: "chart.xyaxis.line", label: "See my trends") {
                    container.router.openTrends()
                }
            }

            if let wellness {
                habitTile(wellness)
            }

            if let latest = reports.first {
                latestReportTile(latest)
            }
        }
    }

    @ViewBuilder
    private var attentionOrInsightSection: some View {
        let attention = overview?.attentionTrends ?? []
        if !attention.isEmpty {
            AppCard(depth: .raised) {
                VStack(alignment: .leading, spacing: AppSpace.md) {
                    CardTag(systemImage: "exclamationmark.triangle.fill", text: "Report values to review", color: palette.warn)

                    ForEach(attention.prefix(4)) { trend in
                        Button {
                            AppHaptics.shared.light()
                            container.router.openTrends(marker: trend.marker)
                        } label: {
                            HStack(spacing: AppSpace.md) {
                                Image(systemName: trend.direction.systemImage)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(trend.latestStatus.color(in: palette))
                                    .frame(width: 24)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(trend.marker)
                                        .font(AppTypography.bodySemibold)
                                        .foregroundStyle(palette.text)
                                    Text("\(trend.pointCount) readings")
                                        .font(AppTypography.small)
                                        .foregroundStyle(palette.muted)
                                }

                                Spacer()

                                Text(trend.latestValueLabel)
                                    .font(AppTypography.bodySemibold)
                                    .foregroundStyle(trend.latestStatus.color(in: palette))

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(palette.muted)
                            }
                            .padding(.vertical, AppSpace.sm)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        } else if let insight = overview?.insight {
            AiInsightCard(
                title: insight.title,
                bodyText: insight.body,
                actionLabel: insight.marker != nil ? "View trend" : nil,
                onInfo: { showAiInfoSheet = true },
                onAction: {
                    if let marker = insight.marker {
                        container.router.openTrends(marker: marker)
                    }
                }
            )
        } else {
            BentoTile(automated: true) {
                VStack(alignment: .leading, spacing: AppSpace.sm) {
                    CardTag(systemImage: "sparkles", text: "Automated insight", color: palette.ai)
                    Text("Upload a second report to unlock trend insights over time.")
                        .font(AppTypography.body)
                        .foregroundStyle(palette.text)
                }
            }
        }
    }

    private func habitTile(_ day: WellnessDay) -> some View {
        AppCard(depth: .calm, action: { container.router.selectedTab = .wellness }) {
            VStack(alignment: .leading, spacing: AppSpace.md) {
                HStack {
                    Text(isFastingToday ? "Fasting day" : "Habit score")
                        .font(AppTypography.h3)
                        .foregroundStyle(palette.text)
                    Spacer()
                    if !isFastingToday {
                        Text("\(day.habitScore) / 100")
                            .font(AppTypography.bodySemibold)
                            .foregroundStyle(palette.primary)
                    }
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.muted)
                }

                Text(isFastingToday ? "Fasting day · goals paused." : day.nextStep)
                    .font(AppTypography.small)
                    .foregroundStyle(palette.muted)

                if !isFastingToday {
                    ProgressBar(progress: Double(day.habitScore) / 100.0)
                }
            }
        }
    }

    private func latestReportTile(_ report: LabReport) -> some View {
        AppCard(depth: .calm, action: { container.router.openReport(id: report.id) }) {
            VStack(alignment: .leading, spacing: AppSpace.sm) {
                HStack {
                    Text("Latest report")
                        .font(AppTypography.smallSemibold)
                        .foregroundStyle(palette.muted)
                    Spacer()
                    Text(report.dateLabel)
                        .font(AppTypography.small)
                        .foregroundStyle(palette.muted)
                }

                Text(report.title)
                    .font(AppTypography.h2)
                    .foregroundStyle(palette.text)

                HStack {
                    StatusLabel(status: report.status, text: report.statusText)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.muted)
                }
            }
        }
    }

    private func loadData(force: Bool) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        async let reportsTask = container.reportsRepository.listReports()
        async let trendsTask = container.insightsRepository.getTrendOverview(forceRefresh: force)
        async let wellnessTask = container.wellnessRepository.today()

        do {
            self.reports = try await reportsTask
        } catch let err as APIError where err.isUnauthorized {
            container.auth.expireSession()
            return
        } catch {
            self.errorMessage = error.localizedDescription
        }

        self.overview = try? await trendsTask
        self.wellness = try? await wellnessTask
    }
}
