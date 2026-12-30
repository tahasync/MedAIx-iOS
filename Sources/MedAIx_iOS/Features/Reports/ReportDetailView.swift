import SwiftUI

public struct ReportDetailView: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let reportId: Int
    private let container: AppContainer

    private enum ViewMode: String, CaseIterable {
        case plainWords = "Plain words"
        case originalText = "Original text"
    }

    @State private var report: LabReport?
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var mode: ViewMode = .plainWords
    @State private var showRenameSheet = false
    @State private var renameText = ""

    public init(reportId: Int, container: AppContainer) {
        self.reportId = reportId
        self.container = container
    }

    public var body: some View {
        AppScreen(insetForNav: false, onRefresh: { await load() }) {
            ScreenHeader(
                title: report?.title ?? "Report",
                subtitle: report?.dateLabel,
                onBack: { dismiss() }
            ) {
                if let report {
                    AppIconButton(systemImage: "pencil", accessibilityLabel: "Rename report") {
                        renameText = report.title
                        showRenameSheet = true
                    }
                }
            }

            if isLoading && report == nil {
                VStack(spacing: AppSpace.cardGap) {
                    SkeletonCard()
                    SkeletonCard()
                    SlowOperationHint(onRetry: { Task { await load() } })
                }
            } else if let errorMessage, report == nil {
                ErrorCardView(
                    title: "Couldn't open this report",
                    message: errorMessage,
                    primaryAction: { Task { await load() } }
                )
            } else if let report {
                reportContent(report)
            }

            AppDisclaimer()
        }
        .navigationBarBackButtonHidden(true)
        .task {
            await load()
        }
        .sheet(isPresented: $showRenameSheet) {
            NavigationStack {
                AppScreen(insetForNav: false) {
                    ScreenHeader(title: "Rename report", subtitle: "1 to 80 characters")
                    AppCard(depth: .calm) {
                        VStack(alignment: .leading, spacing: AppSpace.xl) {
                            AppTextField(label: "Title", placeholder: "Complete Blood Count", text: $renameText)
                            PrimaryButton("Save title") {
                                Task { await performRename() }
                            }
                            .disabled(renameText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }
                }
            }
            .environment(\.appPalette, palette)
        }
    }

    private func reportContent(_ report: LabReport) -> some View {
        VStack(alignment: .leading, spacing: AppSpace.cardGap) {
            if report.isLowConfidence || report.parseNote != nil {
                AppCard(depth: .calm, fill: palette.warnTint) {
                    HStack(alignment: .top, spacing: AppSpace.md) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(palette.warn)
                        VStack(alignment: .leading, spacing: AppSpace.xs) {
                            Text("Check numbers against your paper report")
                                .font(AppTypography.bodySemibold)
                                .foregroundStyle(palette.text)
                            Text(report.parseNote ?? "Image quality was slightly low (\(Int(report.confidence ?? 0))% OCR confidence).")
                                .font(AppTypography.small)
                                .foregroundStyle(palette.text)
                        }
                    }
                }
            }

            HStack(spacing: AppSpace.gridGap) {
                summaryTile(label: "Values read", value: "\(report.valuesRead ?? report.values.count)")
                summaryTile(label: "Need attention", value: "\(report.attentionCount)")
                summaryTile(label: "Date source", value: report.dateSource == "report" ? "Report" : "Upload")
            }

            AiSurface {
                VStack(alignment: .leading, spacing: AppSpace.md) {
                    CardTag(systemImage: "sparkles", text: "In plain words", color: palette.ai)
                    Text(report.summary.isEmpty ? report.simplifiedText : report.summary)
                        .font(AppTypography.body)
                        .foregroundStyle(palette.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if !report.reasoningFactors.isEmpty || !report.matchedTerms.isEmpty || report.dataProvenance != nil {
                ExplainabilityCardView(
                    reasoningFactors: report.reasoningFactors,
                    matchedTerms: report.matchedTerms,
                    provenance: report.dataProvenance,
                    confidence: report.confidence
                )
            }

            HStack(spacing: AppSpace.chipGap) {
                ForEach(ViewMode.allCases, id: \.self) { option in
                    AppChip(option.rawValue, selected: mode == option) {
                        mode = option
                    }
                }
            }
            .padding(.top, AppSpace.xs)

            if mode == .plainWords {
                if report.values.isEmpty {
                    AppCard(depth: .calm) {
                        Text("No structured lab rows were detected automatically. Switch to Original text to read the full OCR capture.")
                            .font(AppTypography.body)
                            .foregroundStyle(palette.muted)
                    }
                } else {
                    ForEach(report.values) { value in
                        valueCard(value)
                    }
                }
            } else {
                AppCard(depth: .calm) {
                    Text(report.originalText.isEmpty ? "No raw text available." : report.originalText)
                        .font(.system(size: 13, design: .monospaced))
                        .foregroundStyle(palette.text)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            let targetMarker = report.values.first(where: { $0.status == .warn || $0.status == .error })?.name ?? report.values.first?.name
            PrimaryButton("See how this changes", systemImage: "chart.xyaxis.line") {
                if let targetMarker {
                    container.router.push(.trendDetail(targetMarker), in: .reports)
                } else {
                    container.router.push(.trendsOverview, in: .reports)
                }
            }
            .padding(.top, AppSpace.md)
        }
    }

    private func summaryTile(label: String, value: String) -> some View {
        BentoTile(depth: .calm, minHeight: 78) {
            VStack(alignment: .leading, spacing: AppSpace.xs) {
                Text(value)
                    .font(AppTypography.h2)
                    .foregroundStyle(palette.text)
                Text(label)
                    .font(AppTypography.small)
                    .foregroundStyle(palette.muted)
                    .lineLimit(1)
            }
        }
    }

    private func valueCard(_ item: ReportValue) -> some View {
        AppCard(depth: .calm) {
            VStack(alignment: .leading, spacing: AppSpace.sm) {
                HStack(alignment: .firstTextBaseline) {
                    Text(item.name)
                        .font(AppTypography.h3)
                        .foregroundStyle(palette.text)
                    Spacer()
                    StatusLabel(status: item.status, text: item.statusText)
                }

                HStack(alignment: .firstTextBaseline, spacing: AppSpace.md) {
                    Text(item.value)
                        .font(AppTypography.h2)
                        .foregroundStyle(palette.text)

                    if let rangeLabel = item.rangeLabel {
                        Text(rangeLabel)
                            .font(AppTypography.small)
                            .foregroundStyle(palette.muted)
                    }
                }

                if let rangeLabel = item.rangeLabel {
                    RangeGaugeBar(status: item.statusText, label: rangeLabel, value: item.value)
                }

                if item.unitCorrected {
                    Text("Unit normalized from OCR scan.")
                        .font(AppTypography.small)
                        .foregroundStyle(palette.muted)
                }

                Text(item.explanation)
                    .font(AppTypography.body)
                    .foregroundStyle(palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func performRename() async {
        let trimmed = String(renameText.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80))
        guard !trimmed.isEmpty else { return }
        do {
            _ = try await container.reportsRepository.renameReport(id: reportId, title: trimmed)
            showRenameSheet = false
            container.toast.show("Report renamed.")
            await load()
        } catch {
            container.toast.show(error.localizedDescription)
        }
    }

    private func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            report = try await container.reportsRepository.getReport(id: reportId)
        } catch let err as APIError where err.isUnauthorized {
            container.auth.expireSession()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
