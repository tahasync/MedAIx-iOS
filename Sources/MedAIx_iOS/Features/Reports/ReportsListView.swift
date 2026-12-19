import SwiftUI

public struct ReportsListView: View {
    @Environment(\.appPalette) private var palette

    private let container: AppContainer

    private enum ReportFilter: String, CaseIterable {
        case all = "All"
        case attention = "Needs attention"
        case last30 = "Last 30 days"
    }

    @State private var reports: [LabReport] = []
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var searchText = ""
    @State private var filter: ReportFilter = .all

    public init(container: AppContainer) {
        self.container = container
    }

    private var filteredReports: [LabReport] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return reports.filter { report in
            switch filter {
            case .all: break
            case .attention:
                guard report.attentionCount > 0 || report.status == .warn || report.status == .error else { return false }
            case .last30:
                guard let date = report.date, date >= cutoff else { return false }
            }

            guard !query.isEmpty else { return true }
            if report.title.lowercased().contains(query) { return true }
            if report.statusText.lowercased().contains(query) { return true }
            if report.values.contains(where: { $0.name.lowercased().contains(query) }) { return true }
            return false
        }
    }

    public var body: some View {
        AppScreen(onRefresh: { await load() }) {
            ScreenHeader(title: "Reports", subtitle: "Your uploaded lab results") {
                AppIconButton(systemImage: "chart.xyaxis.line", accessibilityLabel: "See trends") {
                    container.router.push(.trendsOverview, in: .reports)
                }
            }

            if isLoading && reports.isEmpty {
                VStack(spacing: AppSpace.cardGap) {
                    SkeletonCard()
                    SkeletonCard()
                    SlowOperationHint(onRetry: { Task { await load() } })
                }
            } else if let errorMessage, reports.isEmpty {
                ErrorCardView(
                    title: "Couldn't load reports",
                    message: errorMessage,
                    primaryAction: { Task { await load() } }
                )
            } else if reports.isEmpty {
                EmptyStateView(
                    systemImage: "doc.text.viewfinder",
                    title: "No reports yet",
                    message: "Scan or choose a lab report (JPG, PNG, or PDF) to get a plain-language breakdown.",
                    primaryTitle: "Add a report",
                    primaryAction: { container.router.push(.uploadReport, in: .reports) }
                )
            } else {
                VStack(alignment: .leading, spacing: AppSpace.lg) {
                    AppTextField(
                        label: "",
                        placeholder: "Search reports or markers…",
                        text: $searchText,
                        autocapitalization: .never
                    )

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: AppSpace.chipGap) {
                            ForEach(ReportFilter.allCases, id: \.self) { item in
                                AppChip(item.rawValue, selected: filter == item) {
                                    filter = item
                                }
                            }
                        }
                    }

                    if filteredReports.isEmpty {
                        AppCard(depth: .calm) {
                            Text("No reports match your filter.")
                                .font(AppTypography.body)
                                .foregroundStyle(palette.muted)
                        }
                    } else {
                        VStack(spacing: AppSpace.cardGap) {
                            ForEach(filteredReports) { report in
                                AppCard(depth: .calm, action: {
                                    container.router.push(.reportDetail(report.id), in: .reports)
                                }) {
                                    HStack(spacing: AppSpace.lg) {
                                        IconTile(systemImage: "doc.text.fill")

                                        VStack(alignment: .leading, spacing: AppSpace.xs) {
                                            Text(report.title)
                                                .font(AppTypography.h3)
                                                .foregroundStyle(palette.text)
                                            Text(report.dateLabel)
                                                .font(AppTypography.small)
                                                .foregroundStyle(palette.muted)
                                            StatusLabel(status: report.status, text: report.statusText)
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)

                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(palette.muted)
                                    }
                                }
                            }
                        }
                    }

                    PrimaryButton("Add a report", systemImage: "plus.viewfinder") {
                        container.router.push(.uploadReport, in: .reports)
                    }
                    .padding(.top, AppSpace.md)
                }
            }

            AppDisclaimer()
        }
        .task {
            await load()
        }
    }

    private func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            reports = try await container.reportsRepository.listReports()
        } catch let err as APIError where err.isUnauthorized {
            container.auth.expireSession()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
