import Charts
import SwiftUI

public struct TrendDetailView: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let marker: String
    private let container: AppContainer

    @State private var series: TrendSeries?
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var selectedDate: Date?

    public init(marker: String, container: AppContainer) {
        self.marker = marker
        self.container = container
    }

    public var body: some View {
        AppScreen(insetForNav: false, onRefresh: { await load() }) {
            ScreenHeader(
                title: series?.marker ?? marker,
                subtitle: series?.rangeLabel,
                onBack: { dismiss() }
            )

            if isLoading && series == nil {
                VStack(spacing: AppSpace.cardGap) {
                    SkeletonCard()
                    SkeletonCard()
                }
            } else if let errorMessage, series == nil {
                ErrorCardView(
                    title: "Couldn't load trend",
                    message: errorMessage,
                    primaryAction: { Task { await load() } }
                )
            } else if let series {
                detailContent(series)
            } else {
                EmptyStateView(
                    systemImage: "chart.xyaxis.line",
                    title: "Not enough readings for \(marker)",
                    message: "Once \(marker) appears in your uploaded reports, its chart and history will show here."
                )
            }

            AppDisclaimer()
        }
        .navigationBarBackButtonHidden(true)
        .task {
            await load()
        }
    }

    private func detailContent(_ series: TrendSeries) -> some View {
        let sortedPoints = series.points.sorted { $0.date < $1.date }
        let selectedPoint = nearestPoint(to: selectedDate, in: sortedPoints) ?? sortedPoints.last

        return VStack(alignment: .leading, spacing: AppSpace.cardGap) {
            if let alertTitle = series.alertTitle {
                let isError = series.alertLevel == .error
                AppCard(depth: .calm, fill: isError ? palette.errorTint : palette.warnTint) {
                    VStack(alignment: .leading, spacing: AppSpace.xs) {
                        StatusLabel(status: isError ? .error : .warn, text: alertTitle)
                        if let body = series.alertBody {
                            Text(body)
                                .font(AppTypography.body)
                                .foregroundStyle(palette.text)
                        }
                    }
                }
            }

            AppCard(depth: .raised) {
                VStack(alignment: .leading, spacing: AppSpace.lg) {
                    if let pt = selectedPoint {
                        HStack(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(pt.rawValue) \(series.unit)")
                                    .font(AppTypography.h1)
                                    .foregroundStyle(palette.text)
                                Text("\(pt.dateLabel) · \(pt.dateSource == "report" ? "From the report" : "From your upload")")
                                    .font(AppTypography.small)
                                    .foregroundStyle(palette.muted)
                            }
                            Spacer()
                            StatusLabel(status: pt.status, text: severityLabel(pt.severity))
                        }
                    }

                    chartView(series: series, points: sortedPoints, selectedPoint: selectedPoint)
                        .frame(height: 220)

                    if let rangeLabel = series.rangeLabel {
                        HStack(spacing: AppSpace.sm) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(palette.okTint)
                                .overlay(RoundedRectangle(cornerRadius: 3).stroke(palette.ok, lineWidth: 1))
                                .frame(width: 16, height: 10)
                            Text(rangeLabel)
                                .font(AppTypography.small)
                                .foregroundStyle(palette.muted)
                        }
                    }
                }
            }

            if !series.reasoningFactors.isEmpty || series.dataProvenance != nil {
                ExplainabilityCardView(
                    reasoningFactors: series.reasoningFactors,
                    provenance: series.dataProvenance,
                    triggeringValue: selectedPoint.map { "\($0.rawValue) \(series.unit)" }
                )
            }

            SectionTitle("Readings")

            AppCard(depth: .calm, padding: AppSpace.lg) {
                VStack(spacing: 0) {
                    ForEach(Array(sortedPoints.reversed().enumerated()), id: \.element.id) { index, pt in
                        ListRow(
                            title: "\(pt.rawValue) \(series.unit)",
                            subtitle: "\(pt.dateLabel) · \(pt.dateSource == "report" ? "Report date" : "Upload date")",
                            showDivider: index < sortedPoints.count - 1
                        ) {
                            StatusLabel(status: pt.status, text: severityLabel(pt.severity))
                        }
                    }
                }
            }
        }
    }

    private func chartView(series: TrendSeries, points: [TrendPoint], selectedPoint: TrendPoint?) -> some View {
        let domain = yDomain(series: series, points: points)

        return Chart {
            if let low = series.low, let high = series.high {
                RectangleMark(
                    yStart: .value("Normal Low", low),
                    yEnd: .value("Normal High", high)
                )
                .foregroundStyle(palette.okTint)
            } else if let high = series.high {
                RectangleMark(
                    yStart: .value("Domain Min", domain.lowerBound),
                    yEnd: .value("Normal High", high)
                )
                .foregroundStyle(palette.okTint)
            } else if let low = series.low {
                RectangleMark(
                    yStart: .value("Normal Low", low),
                    yEnd: .value("Domain Max", domain.upperBound)
                )
                .foregroundStyle(palette.okTint)
            }

            ForEach(points) { pt in
                LineMark(
                    x: .value("Date", pt.date),
                    y: .value("Value", pt.value)
                )
                .foregroundStyle(palette.primary)
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

                PointMark(
                    x: .value("Date", pt.date),
                    y: .value("Value", pt.value)
                )
                .foregroundStyle(pt.status.color(in: palette))
                .symbolSize(selectedPoint?.id == pt.id ? 110 : 56)
            }

            if let selectedPoint {
                RuleMark(x: .value("Selected", selectedPoint.date))
                    .foregroundStyle(palette.hairline)
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
            }
        }
        .chartYScale(domain: domain)
        .chartXSelection(value: $selectedDate)
        .chartYAxis {
            AxisMarks(position: .leading) {
                AxisGridLine().foregroundStyle(palette.hairline.opacity(0.6))
                AxisValueLabel().foregroundStyle(palette.muted)
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) {
                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                    .foregroundStyle(palette.muted)
            }
        }
    }

    private func yDomain(series: TrendSeries, points: [TrendPoint]) -> ClosedRange<Double> {
        var values = points.map(\.value)
        if let low = series.low { values.append(low) }
        if let high = series.high { values.append(high) }
        let minV = values.min() ?? 0
        let maxV = values.max() ?? 10
        let span = max(maxV - minV, max(1.0, abs(maxV) * 0.15))
        let pad = span * 0.2
        return (minV - pad)...(maxV + pad)
    }

    private func nearestPoint(to date: Date?, in points: [TrendPoint]) -> TrendPoint? {
        guard let date, !points.isEmpty else { return nil }
        return points.min { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }
    }

    private func severityLabel(_ raw: String) -> String {
        LabSeverity.label(raw)
    }

    private func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            series = try await container.insightsRepository.getTrendSeries(marker: marker)
        } catch let err as APIError where err.isUnauthorized {
            container.auth.expireSession()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
