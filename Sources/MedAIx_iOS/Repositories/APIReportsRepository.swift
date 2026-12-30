import Foundation

public final class APIReportsRepository: ReportsRepository {
    private let client: APIClient

    public init(client: APIClient) {
        self.client = client
    }

    public func listReports() async throws -> [LabReport] {
        let dtos: [ReportSummaryDTO] = try await client.get("/reports")
        return dtos.map(mapSummary)
    }

    public func renameReport(id: Int, title: String) async throws -> String {
        let dto: ReportTitleResponseDTO = try await client.patch(
            "/reports/\(id)",
            body: ReportTitleUpdateDTO(title: title.trimmingCharacters(in: .whitespacesAndNewlines))
        )
        return dto.title
    }

    public func getReport(id: Int) async throws -> LabReport {
        async let summariesTask: [ReportSummaryDTO] = (try? await client.get("/reports")) ?? []
        let simplified: SimplifyResultDTO = try await client.post("/simplify-report", body: SimplifyRequestDTO(reportId: id))
        let summaries = await summariesTask
        let summary = summaries.first(where: { $0.id == id })

        let parsedValues = LabValueParser.parseLabValues(simplified.originalText)
        let attentionCount = summary?.attentionCount ?? parsedValues.filter { $0.status == .warn || $0.status == .error }.count
        let status = mapStatusCode(simplified.statusCode ?? summary?.statusCode, attentionCount: attentionCount)
        let statusText = simplified.statusText ?? summary?.statusText ?? defaultStatusText(status: status, attentionCount: attentionCount)
        let title = summary?.title ?? summary?.derivedTitle ?? LabValueParser.guessReportTitle(simplified.originalText)
        let dateRaw = summary?.reportDate ?? summary?.uploadedAt
        let lead = LabValueParser.leadSentences(simplified.simplifiedText)

        return LabReport(
            id: simplified.id,
            title: title,
            dateLabel: AppDateFormatting.displayDate(from: dateRaw),
            date: AppDateFormatting.parseISODay(dateRaw),
            dateSource: summary?.reportDateSource ?? "upload",
            status: status,
            statusText: statusText,
            attentionCount: attentionCount,
            valuesRead: summary?.valuesRead ?? parsedValues.count,
            summary: lead.isEmpty ? simplified.simplifiedText : lead,
            values: parsedValues,
            originalText: simplified.originalText,
            simplifiedText: simplified.simplifiedText,
            confidence: summary?.confidence,
            termsSimplified: simplified.termsSimplified,
            matchedTerms: simplified.matchedTerms ?? [],
            reasoningFactors: simplified.reasoningFactors ?? [],
            dataProvenance: simplified.dataProvenance,
            hasSimplified: true,
            parseNote: summary?.parseNote,
            statusCode: simplified.statusCode ?? summary?.statusCode,
            duplicate: false
        )
    }

    public func uploadAndExplain(
        fileData: Data,
        filename: String,
        mimeType: String,
        uploadId: String,
        onPhase: @Sendable (UploadPhase) -> Void
    ) async throws -> LabReport {
        onPhase(.uploading)
        let ocr = try await client.uploadReport(
            fileData: fileData,
            filename: filename,
            mimeType: mimeType,
            uploadId: uploadId
        )

        onPhase(.explaining)
        let simplified: SimplifyResultDTO = try await client.post("/simplify-report", body: SimplifyRequestDTO(reportId: ocr.id))

        let parsedValues = LabValueParser.parseLabValues(simplified.originalText)
        let attentionCount = ocr.attentionCount ?? parsedValues.filter { $0.status == .warn || $0.status == .error }.count
        let status = mapStatusCode(simplified.statusCode ?? ocr.statusCode, attentionCount: attentionCount)
        let statusText = simplified.statusText ?? ocr.statusText ?? defaultStatusText(status: status, attentionCount: attentionCount)
        let title = ocr.title ?? LabValueParser.guessReportTitle(simplified.originalText)
        let today = Date()

        return LabReport(
            id: ocr.id,
            title: title,
            dateLabel: AppDateFormatting.displayDate(from: AppDateFormatting.isoDay(from: today)),
            date: today,
            dateSource: "upload",
            status: status,
            statusText: statusText,
            attentionCount: attentionCount,
            valuesRead: ocr.valuesRead ?? parsedValues.count,
            summary: LabValueParser.leadSentences(simplified.simplifiedText),
            values: parsedValues,
            originalText: simplified.originalText,
            simplifiedText: simplified.simplifiedText,
            confidence: ocr.confidence,
            termsSimplified: simplified.termsSimplified,
            matchedTerms: simplified.matchedTerms ?? [],
            reasoningFactors: simplified.reasoningFactors ?? [],
            dataProvenance: simplified.dataProvenance,
            hasSimplified: true,
            parseNote: ocr.parseNote,
            statusCode: simplified.statusCode ?? ocr.statusCode,
            duplicate: ocr.duplicate ?? false
        )
    }

    private func mapSummary(_ dto: ReportSummaryDTO) -> LabReport {
        let attention = dto.attentionCount ?? 0
        let status = mapStatusCode(dto.statusCode, attentionCount: attention)
        let statusText = dto.statusText ?? defaultStatusText(status: status, attentionCount: attention)
        let dateRaw = dto.reportDate ?? dto.uploadedAt

        return LabReport(
            id: dto.id,
            title: dto.title ?? dto.derivedTitle ?? "Lab report",
            dateLabel: AppDateFormatting.displayDate(from: dateRaw),
            date: AppDateFormatting.parseISODay(dateRaw),
            dateSource: dto.reportDateSource ?? "upload",
            status: status,
            statusText: statusText,
            attentionCount: attention,
            valuesRead: dto.valuesRead,
            confidence: dto.confidence,
            hasSimplified: dto.hasSimplified ?? false,
            parseNote: dto.parseNote,
            statusCode: dto.statusCode
        )
    }

    private func mapStatusCode(_ code: String?, attentionCount: Int) -> ValueStatus {
        switch code {
        case "attention": return .warn
        case "in_range": return .ok
        case "partial": return .warn
        case "no_values", "not_explained": return .neutral
        default:
            return attentionCount > 0 ? .warn : .ok
        }
    }

    private func defaultStatusText(status: ValueStatus, attentionCount: Int) -> String {
        if attentionCount > 0 { return "\(attentionCount) need attention" }
        return status == .ok ? "All in range" : "Ready to review"
    }
}
