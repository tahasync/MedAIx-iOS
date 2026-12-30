import Foundation

public actor APIInsightsRepository: InsightsRepository {
    private let client: APIClient
    private var cachedOverview: TrendOverview?
    private var cachedAt: Date?
    private let ttl: TimeInterval = 20

    public init(client: APIClient) {
        self.client = client
    }

    public func invalidateCache() async {
        cachedOverview = nil
        cachedAt = nil
    }

    public func getTrendOverview(forceRefresh: Bool = false) async throws -> TrendOverview {
        if !forceRefresh, let cached = cachedOverview, let cachedAt, Date().timeIntervalSince(cachedAt) < ttl {
            return cached
        }

        let dto: RiskTrendsResponseDTO = try await client.get("/risk-trends")
        let overview = mapOverview(dto)
        cachedOverview = overview
        cachedAt = Date()
        return overview
    }

    public func getTrendSeries(marker: String) async throws -> TrendSeries? {
        let overview = try await getTrendOverview(forceRefresh: false)
        return overview.trends.first { $0.marker.caseInsensitiveCompare(marker) == .orderedSame }?.series
    }

    private func mapOverview(_ dto: RiskTrendsResponseDTO) -> TrendOverview {
        let insight = dto.insight.map {
            TrendInsight(marker: $0.marker, title: $0.title, body: $0.body)
        }

        let trends: [MarkerTrend] = dto.trends.map { item in
            let points: [TrendPoint] = item.points.compactMap { pt in
                let date = AppDateFormatting.parseISODay(pt.date) ?? Date()
                let status = ValueStatus(rawValue: pt.status ?? "neutral") ?? .neutral
                return TrendPoint(
                    id: "\(item.marker)-\(pt.date)-\(pt.reportId ?? 0)",
                    reportId: pt.reportId,
                    date: date,
                    dateLabel: AppDateFormatting.displayDate(from: pt.date),
                    dateSource: pt.dateSource ?? "report",
                    value: pt.value,
                    rawValue: pt.rawValue ?? String(format: "%g", pt.value),
                    status: status,
                    severity: pt.severity ?? "unknown"
                )
            }

            let alertLevel = item.alert?.level.flatMap(ValueStatus.init(rawValue:))
            let series = TrendSeries(
                marker: item.marker,
                unit: item.unit ?? "",
                points: points,
                low: item.range?.low,
                high: item.range?.high,
                unitCorrected: item.unitCorrected ?? false,
                rangeLabel: item.range?.label,
                alertTitle: item.alert?.title,
                alertBody: item.alert?.body,
                alertLevel: alertLevel,
                reasoningFactors: item.reasoningFactors ?? [],
                dataProvenance: item.dataProvenance
            )

            let direction = TrendDirection(rawValue: item.direction ?? "stable") ?? .stable
            let latestStatus = points.last?.status ?? .neutral

            return MarkerTrend(
                marker: item.marker,
                unit: item.unit ?? "",
                focus: item.focus ?? false,
                direction: direction,
                latestStatus: latestStatus,
                pointCount: points.count,
                series: series
            )
        }

        return TrendOverview(
            reportsCount: dto.reportsCount,
            needsReports: dto.needsReports,
            insight: insight,
            trends: trends
        )
    }
}
