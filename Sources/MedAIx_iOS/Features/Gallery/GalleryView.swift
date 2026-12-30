import SwiftUI

public struct GalleryView: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let container: AppContainer

    @State private var items: [GalleryItem] = []
    @State private var filter: GalleryItemKind = .all
    @State private var searchText = ""
    @State private var isLoading = true
    @State private var selectedItem: GalleryItem?

    public init(container: AppContainer) {
        self.container = container
    }

    private var filteredItems: [GalleryItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return items.filter { item in
            if filter != .all && item.kind != filter { return false }
            guard !query.isEmpty else { return true }
            return item.title.lowercased().contains(query) || item.subtitle.lowercased().contains(query)
        }
    }

    public var body: some View {
        AppScreen(insetForNav: false, onRefresh: { await load() }) {
            ScreenHeader(
                title: "Records gallery",
                subtitle: "Reports and scanned medicine labels",
                onBack: { dismiss() }
            )

            AppTextField(
                label: "",
                placeholder: "Search records…",
                text: $searchText,
                autocapitalization: .never
            )
            .padding(.bottom, AppSpace.md)

            HStack(spacing: AppSpace.chipGap) {
                ForEach(GalleryItemKind.allCases, id: \.self) { kind in
                    AppChip(kind.rawValue, selected: filter == kind) { filter = kind }
                }
            }
            .padding(.bottom, AppSpace.lg)

            if isLoading && items.isEmpty {
                SkeletonCard()
            } else if filteredItems.isEmpty {
                EmptyStateView(
                    systemImage: "photo.stack",
                    title: "No records found",
                    message: "Uploaded lab reports and scanned medicine labels will appear here."
                )
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: AppSpace.gridGap), GridItem(.flexible(), spacing: AppSpace.gridGap)], spacing: AppSpace.gridGap) {
                    ForEach(filteredItems) { item in
                        BentoTile(depth: .calm, minHeight: 132, action: { selectedItem = item }) {
                            VStack(alignment: .leading, spacing: AppSpace.sm) {
                                HStack {
                                    Image(systemName: item.kind == .report ? "doc.text.fill" : "pills.fill")
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundStyle(item.kind == .report ? palette.primary : palette.ai)
                                    Spacer()
                                    Circle()
                                        .fill(item.status.color(in: palette))
                                        .frame(width: 8, height: 8)
                                }
                                Spacer(minLength: 4)
                                Text(item.title)
                                    .font(AppTypography.bodySemibold)
                                    .foregroundStyle(palette.text)
                                    .lineLimit(2)
                                Text(item.dateLabel)
                                    .font(AppTypography.small)
                                    .foregroundStyle(palette.muted)
                            }
                        }
                    }
                }
            }

            AppDisclaimer()
        }
        .navigationBarBackButtonHidden(true)
        .task { await load() }
        .sheet(item: $selectedItem) { item in
            NavigationStack {
                AppScreen(insetForNav: false) {
                    ScreenHeader(title: item.title, subtitle: item.dateLabel)
                    AppCard(depth: .raised) {
                        VStack(alignment: .leading, spacing: AppSpace.lg) {
                            IconTile(
                                systemImage: item.kind == .report ? "doc.text.fill" : "pills.fill",
                                size: 56,
                                iconSize: 26
                            )
                            Text(item.subtitle)
                                .font(AppTypography.body)
                                .foregroundStyle(palette.text)
                            StatusLabel(status: item.status, text: item.kind == .report ? "Lab report" : "Medicine label")

                            if let reportId = item.reportId {
                                PrimaryButton("Open report") {
                                    selectedItem = nil
                                    container.router.openReport(id: reportId)
                                }
                            } else {
                                PrimaryButton("Open medicines") {
                                    selectedItem = nil
                                    container.router.push(.meds, in: .settings)
                                }
                            }
                        }
                    }
                }
            }
            .environment(\.appPalette, palette)
        }
    }

    private func load() async {
        isLoading = true
        defer { isLoading = false }
        let reports = (try? await container.reportsRepository.listReports()) ?? []
        let meds = (try? await container.medsRepository.list()) ?? []

        var collected: [GalleryItem] = reports.map {
            GalleryItem(
                id: "report-\($0.id)",
                kind: .report,
                title: $0.title,
                dateLabel: $0.dateLabel,
                subtitle: $0.statusText,
                status: $0.status,
                reportId: $0.id
            )
        }
        collected.append(contentsOf: meds.map {
            GalleryItem(
                id: "med-\($0.id)",
                kind: .label,
                title: $0.displayTitle,
                dateLabel: $0.frequency,
                subtitle: $0.notes.isEmpty ? "Scheduled: \($0.scheduleTimes.joined(separator: ", "))" : $0.notes,
                status: .neutral,
                medicineId: $0.id
            )
        })
        items = collected
    }
}
