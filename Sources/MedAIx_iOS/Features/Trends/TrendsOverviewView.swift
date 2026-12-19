import SwiftUI

public struct TrendsOverviewView: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let container: AppContainer

    @State private var overview: TrendOverview?
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var showInfoSheet = false

    public init(container: AppContainer) {
        self.container = container
    }

    public var body: some View {
        AppScreen(insetForNav: false, onRefresh: { await load(force: true) }) {
            ScreenHeader(
                title: "Trends",
                subtitle: "How your lab markers change across reports",
                onBack: { dismiss() }
            )

            if isLoading && overview == nil {
                VStack(spacing: AppSpace.cardGap) {
                    SkeletonCard()
                    SkeletonCard()
                    SlowOperationHint(onRetry: { Task { await load(force: true) } })
                }
            } else if let errorMessage, overview == nil {
                ErrorCardView(
                    title: "Couldn't load trends",
                    message: errorMessage,
                    primaryAction: { Task { await load(force: true) } }
                )
            } else if let overview {
                if overview.needsReports || overview.trends.isEmpty {
                    EmptyStateView(
                        systemImage: "chart.xyaxis.line",
                        title: "Trends need at least 2 reports",
                        message: "Upload another lab report to compare markers side by side and spot rising or falling patterns.",
                        primaryTitle: "Add a report",
                        primaryAction: { container.router.push(.uploadReport, in: .reports) }
                    )
                } else {
                    trendsContent(overview)
                }
            }

            AppDisclaimer()
        }
        .navigationBarBackButtonHidden(true)
        .task {
            await load(force: false)
        }
        .sheet(isPresented: $showInfoSheet) {
            NavigationStack {
                AppScreen(insetForNav: false) {
                    ScreenHeader(title: "About trend insights", subtitle: "Informational summary")
                    AppCard(depth: .calm) {
                        Text("MedAIx plots repeated markers across your reports and flags rising streaks or out-of-range readings so you know what to discuss with your clinician.")
                            .font(AppTypography.body)
                            .foregroundStyle(palette.text)
                    }
                    PrimaryButton("Got it") { showInfoSheet = false }
                        .padding(.top, AppSpace.xl)
                }
            }
            .environment(\.appPalette, palette)
        }
    }

    private func trendsContent(_ overview: TrendOverview) -> some View {
        VStack(alignment: .leading, spacing: AppSpace.cardGap) {
            if let insight = overview.insight {
                AiInsightCard(
                    title: insight.title,
                    bodyText: insight.body,
                    actionLabel: insight.marker != nil ? "Inspect \(insight.marker!)" : nil,
                    onInfo: { showInfoSheet = true },
                    onAction: {
                        if let marker = insight.marker {
                            container.router.push(.trendDetail(marker), in: .reports)
                        }
                    }
                )
            }

            let attention = overview.attentionTrends
            if !attention.isEmpty {
                SectionTitle("Worth a look")
                ForEach(attention) { trend in
                    trendRow(trend)
                }
            }

            SectionTitle("All values", first: attention.isEmpty)
            ForEach(overview.trends) { trend in
                trendRow(trend)
            }
        }
    }

    private func trendRow(_ trend: MarkerTrend) -> some View {
        AppCard(depth: .calm, action: {
            container.router.push(.trendDetail(trend.marker), in: .reports)
        }) {
            HStack(spacing: AppSpace.lg) {
                IconTile(systemImage: trend.direction.systemImage)

                VStack(alignment: .leading, spacing: AppSpace.xs) {
                    Text(trend.marker)
                        .font(AppTypography.h3)
                        .foregroundStyle(palette.text)
                    Text("\(trend.pointCount) reports · Latest \(trend.latestValueLabel)")
                        .font(AppTypography.small)
                        .foregroundStyle(palette.muted)
                    StatusLabel(
                        status: trend.latestStatus,
                        text: statusWord(for: trend.latestStatus)
                    )
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(palette.muted)
            }
        }
    }

    private func statusWord(for status: ValueStatus) -> String {
        switch status {
        case .ok: "In range"
        case .warn: "Borderline"
        case .error: "Out of range"
        case .neutral: "Tracked"
        }
    }

    private func load(force: Bool) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            overview = try await container.insightsRepository.getTrendOverview(forceRefresh: force)
        } catch let err as APIError where err.isUnauthorized {
            container.auth.expireSession()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
